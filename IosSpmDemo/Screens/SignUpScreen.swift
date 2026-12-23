import SwiftUI

struct SignUpScreen: View {
    @State private var form = SignUpForm()
    @State private var errors: [SignUpField: String] = [:]
    @State private var greeting: String?

    var body: some View {
        Form {
            Section("Your details") {
                TextField("Name", text: $form.name)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("form.name")
                errorText(.name)

                TextField("Email", text: $form.email)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("form.email")
                errorText(.email)

                SecureField("Password", text: $form.password)
                    .accessibilityIdentifier("form.password")
                PasswordStrengthMeter(strength: PasswordRules.evaluate(form.password).strength)
                    .accessibilityIdentifier("form.strength")
                errorText(.password)

                TextField("Age", text: $form.age)
                    .keyboardType(.numberPad)
                    .accessibilityIdentifier("form.age")
                errorText(.age)
            }
            if let greeting {
                Section {
                    // One accessibility element that reads the greeting. Without
                    // this, the check mark is its own element that VoiceOver reads
                    // as "Selected", and the identifier lands on both children.
                    Label {
                        Text(greeting)
                    } icon: {
                        Image(systemName: "checkmark.circle.fill")
                            .accessibilityHidden(true)
                    }
                    .foregroundStyle(.green)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("form.success")
                }
            }
        }
        .navigationTitle("Sign up")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Submit", action: submit)
                    .accessibilityIdentifier("form.submit")
            }
        }
    }

    @ViewBuilder
    private func errorText(_ field: SignUpField) -> some View {
        if let message = errors[field] {
            ValidationMessage(text: message)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("form.error.\(field.rawValue)")
        }
    }

    private func submit() {
        errors = form.validate()
        greeting = errors.isEmpty ? form.greeting : nil
    }
}
