import LocalAuthentication
import SwiftUI

struct AppLockGateView<Content: View>: View {
    @Environment(\.scenePhase) private var scenePhase
    let isLockEnabled: Bool
    @ViewBuilder let content: () -> Content

    @State private var isUnlocked: Bool = false
    @State private var authErrorMessage: String?

    var body: some View {
        ZStack {
            if !isLockEnabled || isUnlocked {
                content()
                    .blur(radius: (isLockEnabled && scenePhase != .active) ? 20 : 0)
            } else {
                lockedOverlay
            }
        }
        .onAppear {
            if isLockEnabled && !isUnlocked {
                authenticate()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if isLockEnabled && newPhase == .background {
                isUnlocked = false
            }
        }
    }

    private var lockedOverlay: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Color.teal.opacity(0.16))
                    .frame(width: 80, height: 80)
                Image(systemName: "faceid")
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundStyle(.teal)
            }

            Text("Impulse Pause Locked")
                .font(.title3.bold())

            Text("Authenticate to view your Pause Vault, hourly rate, and savings insights.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)

            if let authErrorMessage {
                Text(authErrorMessage)
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            Button {
                authenticate()
            } label: {
                Label("Unlock Vault", systemImage: "lock.open.fill")
                    .font(.headline)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(.teal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }

    private func authenticate() {
        let context = LAContext()
        var error: NSError?

        if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) {
            context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: "Unlock Impulse Pause"
            ) { success, evalError in
                Task { @MainActor in
                    if success {
                        isUnlocked = true
                        authErrorMessage = nil
                    } else {
                        authErrorMessage = evalError?.localizedDescription
                    }
                }
            }
        } else {
            // Device/Simulator has neither biometrics nor a passcode configured
            isUnlocked = true
        }
    }
}
