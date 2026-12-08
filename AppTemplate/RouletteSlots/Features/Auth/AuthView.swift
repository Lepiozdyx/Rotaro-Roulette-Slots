import SwiftUI

struct AuthView: View {
    @Environment(AppStore.self) private var store

    enum Mode: Hashable { case signIn, register }

    @State private var mode: Mode = .signIn
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirm = ""
    @State private var birthDate: Date?
    @State private var accepted = false

    @State private var showDOB = false
    @State private var showRules = false
    @State private var errorText: String?
    @State private var shake: CGFloat = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ClubWelcomeHeader()
                LuxSegmented(options: [(Mode.signIn, "Sign in"), (Mode.register, "New profile")], selection: $mode)
                    .padding(.top, 26)
                    .padding(.bottom, 18)

                VStack(spacing: 12) {
                    if mode == .register {
                        LuxField(title: "Full name", text: $name, contentType: .name, capitalization: .words,
                                 error: nameError)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    LuxField(title: "Email", text: $email, keyboard: .emailAddress, contentType: .emailAddress,
                             error: emailError)
                    LuxField(title: "Password", text: $password, isSecure: true,
                             contentType: mode == .register ? .newPassword : .password, error: passwordError)
                    if mode == .register {
                        Group {
                            LuxField(title: "Repeat password", text: $confirm, isSecure: true,
                                     contentType: .newPassword, error: confirmError)
                            LuxDateField(title: "Date of birth", date: birthDate, error: ageError) { showDOB = true }
                            Toggle(isOn: $accepted) {
                                Text("I am 18 or older and accept the club rules")
                                    .font(LuxFont.text(14))
                                    .foregroundStyle(Lux.ivory.opacity(0.85))
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .toggleStyle(GoldToggleStyle())
                            .padding(.top, 6)
                            Button { showRules = true } label: {
                                HStack(spacing: 6) {
                                    LuxIcon(.book, size: 16, color: Lux.g2)
                                    Text("Club rules").font(LuxFont.text(14, .demibold)).foregroundStyle(Lux.g1)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }

                if let errorText {
                    HStack(spacing: 10) {
                        LuxIcon(.lock, size: 16, color: Lux.wine)
                        Text(errorText).font(LuxFont.text(13, .medium)).foregroundStyle(Lux.wine)
                        Spacer(minLength: 0)
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Lux.wine.opacity(0.1)))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Lux.wine.opacity(0.4), lineWidth: 0.75))
                    .padding(.top, 14)
                    .modifier(Shake(animatableData: shake))
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }

                Button(action: submit) {
                    Text(mode == .signIn ? "Enter the club" : "Create profile")
                }
                .buttonStyle(GoldButtonStyle(sheen: false))
                .disabled(!isValid)
                .padding(.top, 22)

                VStack(spacing: 10) {
                    Text("Guests 18+ only")
                        .font(LuxFont.text(12)).foregroundStyle(Lux.muted.opacity(0.8))
                    Button("What is the club?") {
                        Haptics.tap()
                        store.hasSeenOnboarding = false
                    }
                    .font(LuxFont.text(13, .demibold))
                    .foregroundStyle(Lux.g2)
                }
                .padding(.top, 22)
                .padding(.bottom, 30)
            }
            .padding(.horizontal, 24)
            .animation(.spring(response: 0.5, dampingFraction: 0.86), value: mode)
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: errorText)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .ignoresSafeArea(.container, edges: .top)
        .onChange(of: mode) { _, _ in errorText = nil }
        .sheet(isPresented: $showDOB) {
            DOBSheet(date: $birthDate)
                .presentationDetents([.height(380)])
                .presentationBackground(Lux.bg1)
                .presentationCornerRadius(28)
        }
        .sheet(isPresented: $showRules) {
            RulesView()
                .presentationBackground(Lux.bg1)
                .presentationCornerRadius(28)
        }
    }

    // MARK: Validation

    private var emailValid: Bool {
        email.trimmingCharacters(in: .whitespaces)
            .range(of: #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#, options: .regularExpression) != nil
    }
    private var age: Int? {
        guard let birthDate else { return nil }
        return Fmt.cal.dateComponents([.year], from: birthDate, to: .now).year
    }

    private var nameError: String? {
        guard !name.isEmpty else { return nil }
        return name.trimmingCharacters(in: .whitespaces).count < 2 ? "Please enter your full name" : nil
    }
    private var emailError: String? {
        guard mode == .register, !email.isEmpty else { return nil }
        return emailValid ? nil : "Check your email address"
    }
    private var passwordError: String? {
        guard mode == .register, !password.isEmpty else { return nil }
        return password.count < 8 ? "At least 8 characters" : nil
    }
    private var confirmError: String? {
        guard !confirm.isEmpty else { return nil }
        return confirm == password ? nil : "Passwords don't match"
    }
    private var ageError: String? {
        guard let age else { return nil }
        return age < 18 ? "You must be 18 or older to join" : nil
    }

    private var isValid: Bool {
        switch mode {
        case .signIn:
            return !email.trimmingCharacters(in: .whitespaces).isEmpty && !password.isEmpty
        case .register:
            return name.trimmingCharacters(in: .whitespaces).count >= 2 && emailValid && password.count >= 8
                && confirm == password && (age ?? 0) >= 18 && accepted
        }
    }

    private func submit() {
        guard isValid else { return }
        hideKeyboard()
        errorText = nil
        do {
            if mode == .signIn {
                try store.signIn(email: email, password: password)
            } else if let birthDate {
                try store.register(name: name, email: email, password: password, birthDate: birthDate)
            }
            Haptics.success()
        } catch {
            errorText = error.localizedDescription
            withAnimation(.linear(duration: 0.45)) { shake += 1 }
            Haptics.warning()
        }
    }
}

struct ClubWelcomeHeader: View {
    var body: some View {
        VStack(spacing: 0) {
            hero
            brand
        }
    }

    // Decorative layer lives in an overlay so it never widens the form.
    private var hero: some View {
        Color.clear
            .frame(height: 300)
            .overlay(alignment: .top) {
                ZStack(alignment: .top) {
                    DecoFan(rays: 25)
                        .stroke(Lux.g2.opacity(0.14), lineWidth: 0.8)
                        .frame(width: 560, height: 280)
                        .offset(y: 10)
                    RouletteWheel(rpm: 2.2, ball: true)
                        .frame(width: 440, height: 440)
                        .offset(y: -170)
                }
                .frame(width: 560, height: 300, alignment: .top)
                .mask(LinearGradient(stops: [.init(color: .black, location: 0.0),
                                             .init(color: .black, location: 0.6),
                                             .init(color: .clear, location: 0.97)],
                                     startPoint: .top, endPoint: .bottom))
            }
    }

    private var brand: some View {
        VStack(spacing: 10) {
            DecoDivider(width: 170)
            VStack(spacing: 0) {
                Text("Rotaro")
                    .font(LuxFont.display(46))
                    .foregroundStyle(Lux.ivory)
                Text("Roulette & Slots")
                    .font(LuxFont.display(30))
                    .foregroundStyle(Lux.ivory.opacity(0.92))
            }
            .minimumScaleFactor(0.8)
            .lineLimit(1)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Rotaro Roulette & Slots")
            Text("Private Club · Est. 1924")
                .font(LuxFont.text(11, .demibold))
                .tracking(4)
                .textCase(.uppercase)
                .foregroundStyle(Lux.g2)
        }
        .appearIn(0.1)
    }
}

func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}

private struct DOBSheet: View {
    @Binding var date: Date?
    @Environment(\.dismiss) private var dismiss
    @State private var draft = Fmt.cal.date(byAdding: .year, value: -25, to: .now) ?? .now

    var body: some View {
        VStack(spacing: 16) {
            Text("Date of birth").luxLabel()
                .padding(.top, 24)
            DatePicker("", selection: $draft, in: ...Date.now, displayedComponents: .date)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .environment(\.locale, Fmt.locale)
                .colorScheme(.dark)
            Button("Done") {
                Haptics.tap()
                date = draft
                dismiss()
            }
            .buttonStyle(GoldButtonStyle())
        }
        .padding(.horizontal, 24)
        .onAppear { if let date { draft = date } }
    }
}

struct RulesView: View {
    @Environment(\.dismiss) private var dismiss

    private let rules: [(String, String)] = [
        ("Age", "The club is open to guests aged 18 and over. ID may be requested at the entrance."),
        ("Booking", "Each session lasts 30 minutes. Your seat is held for 15 minutes after the start, then released."),
        ("Changes", "You can reschedule or cancel a visit up to 30 minutes before it starts."),
        ("Limit", "You can hold up to five active bookings at a time."),
        ("Points", "100 welcome points when you join and 25 points for every completed visit."),
        ("Dress code", "Smart casual. No sportswear or beach footwear."),
        ("Responsible play", "Play for fun and set your limits in advance. If it stops being fun, take a break."),
    ]
    private let numerals = ["I", "II", "III", "IV", "V", "VI", "VII"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("Club").luxLabel()
                    Spacer()
                    CircleIconButton(.close, label: "Close") { dismiss() }
                }
                Text("Club rules").font(LuxFont.display(36)).foregroundStyle(Lux.ivory)
                DecoDivider()
                ForEach(rules.indices, id: \.self) { i in
                    HStack(alignment: .top, spacing: 16) {
                        Text(numerals[i])
                            .font(LuxFont.display(22))
                            .foregroundStyle(Lux.gold)
                            .frame(width: 44, alignment: .leading)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(rules[i].0).font(LuxFont.text(16, .demibold)).foregroundStyle(Lux.ivory)
                            Text(rules[i].1).font(LuxFont.text(14)).foregroundStyle(Lux.muted).lineSpacing(3)
                        }
                    }
                    .appearIn(Double(i) * 0.05)
                }
            }
            .padding(24)
        }
        .background(FeltBackground())
    }
}
