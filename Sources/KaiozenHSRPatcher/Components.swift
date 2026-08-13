import SwiftUI

struct RequirementRow<Trailing: View>: View {
    let icon: String
    let title: String
    let detail: String
    let ok: Bool
    let warning: Bool
    private let trailing: () -> Trailing

    init(icon: String, title: String, detail: String, ok: Bool, warning: Bool, @ViewBuilder trailing: @escaping () -> Trailing) {
        self.icon = icon
        self.title = title
        self.detail = detail
        self.ok = ok
        self.warning = warning
        self.trailing = trailing
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .frame(width: 28)
                .foregroundStyle(ok ? .green : (warning ? .orange : .secondary))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.medium)
                Text(detail).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            trailing()
            Image(systemName: ok ? "checkmark.circle.fill" : (warning ? "exclamationmark.triangle.fill" : "circle"))
                .foregroundStyle(ok ? .green : (warning ? .orange : .secondary))
        }
        .padding(.vertical, 11)
    }
}

struct StatusCard: View {
    let title: String
    let message: String
    let good: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: good ? "checkmark.seal.fill" : "wrench.and.screwdriver.fill")
                .font(.title2)
                .foregroundStyle(good ? .green : .orange)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(message).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct BusyOverlay: View {
    let text: String
    var body: some View {
        ZStack {
            Color.black.opacity(0.18).ignoresSafeArea()
            VStack(spacing: 14) {
                ProgressView().controlSize(.large)
                Text(text).fontWeight(.medium)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 22)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }
}
