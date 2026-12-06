import SwiftUI
import LocalAuthentication

/// Shown at app launch. First launch lets the user set a passcode; later
/// launches require passcode or biometrics. No cancel button — you cannot
/// dismiss the app gate (iOS has no supported "quit app" API).
struct AppEntryGateView: View {
    @EnvironmentObject var auth: AuthManager
    let onUnlocked: () -> Void

    @State private var code = ""
    @State private var confirm = ""
    @State private var message = ""

    private var isSetup: Bool { !auth.isPasscodeSet }

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    Spacer(minLength: 40)

                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(LinearGradient(colors: [Theme.accent, Theme.accent2],
                                                        startPoint: .topLeading, endPoint: .bottomTrailing))

                    Text("主题剧场").font(.title.bold()).foregroundColor(Theme.text)
                    Text(isSetup ? "首次使用请设置进入密钥" : "请验证身份以进入")
                    Text("只需验证这一次，进入后不再重复要求密码")
                        .font(.caption).foregroundColor(Theme.text2)
                        .font(.subheadline).foregroundColor(Theme.text2)

                    VStack(spacing: 14) {
                        SecureField("密钥", text: $code)
                            .textContentType(.password).keyboardType(.numberPad)
                            .padding(14).background(Theme.surface2)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .foregroundColor(Theme.text)
                            .accessibilityLabel("进入密钥输入框")

                        if isSetup {
                            SecureField("再次确认密钥", text: $confirm)
                                .textContentType(.password).keyboardType(.numberPad)
                                .padding(14).background(Theme.surface2)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .foregroundColor(Theme.text)
                                .accessibilityLabel("确认密钥输入框")
                        }

                        if !message.isEmpty {
                            Text(message).font(.footnote).foregroundColor(Theme.danger)
                        }

                        Button(action: submit) {
                            Text(isSetup ? "设置并进入" : "进入").primaryButton()
                        }

                        if auth.biometricAvailable() && !isSetup {
                            Button {
                                Task {
                                    do {
                                        try await auth.authenticateBiometric(reason: "验证身份以进入主题剧场")
                                        onUnlocked()
                                    } catch {
                                        message = "生物识别未通过，请用密钥"
                                    }
                                }
                            } label: {
                                Label(auth.biometryType() == .faceID ? "使用面容 ID 进入" : "使用触控 ID 进入",
                                      systemImage: auth.biometryType() == .faceID ? "faceid" : "touchid")
                                .foregroundColor(Theme.accent)
                                .frame(maxWidth: .infinity, minHeight: 44)
                            }
                        }

                        if auth.isLockedOut(), let deadline = auth.lockoutDeadline() {
                            Text("尝试次数过多，请等待 \(deadline, style: .time) 后重试")
                                .font(.footnote).foregroundColor(Theme.danger)
                        }
                    }

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 28)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private func submit() {
        if isSetup {
            guard code.count >= 6 else { message = "密钥至少 6 位"; return }
            guard code == confirm else { message = "两次输入不一致"; return }
            do { try auth.setPasscode(code); onUnlocked() } catch { message = "设置失败" }
        } else {
            if auth.verifyPasscode(code) { onUnlocked() }
            else { message = "密钥错误，剩余 \(auth.remainingAttempts()) 次"; code = "" }
        }
    }
}
