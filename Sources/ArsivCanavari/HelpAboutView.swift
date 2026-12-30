import SwiftUI

struct HelpAboutView: View {
    @AppStorage("interfaceLanguage") private var interfaceLanguage = "system"

    private var appLocale: Locale {
        let identifier = interfaceLanguage == "system"
            ? (Locale.preferredLanguages.first ?? "tr")
            : interfaceLanguage
        return Locale(identifier: identifier)
    }

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.1"
    }

    private var year: Int {
        Calendar.current.component(.year, from: Date())
    }

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                AppIconImage()
                    .frame(width: 76, height: 76)
            }

            Text("Arşiv Canavarı")
                .font(.system(size: 24, weight: .bold, design: .rounded))

            VStack(spacing: 7) {
                Text("Sürüm \(version)")
                Text("Yıl \(year)")
                Text("Yapay zeka ile kodlanmıştır.")
                    .foregroundStyle(.secondary)
            }
            .font(.system(size: 13))

            Spacer(minLength: 0)
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.08, green: 0.09, blue: 0.12))
        .preferredColorScheme(.dark)
        .environment(\.locale, appLocale)
    }
}
