import AppKit
import SwiftUI

struct SettingsView: View {
    @Bindable var store: TodoStore
    var onBack: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // Header
                HStack(spacing: 8) {
                    Button(action: onBack) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 11, weight: .bold))
                            Text("Kembali")
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundStyle(Color.googleBlueLight)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.googleBlue.opacity(0.14), in: Capsule())
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text("Pengaturan")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(.white)

                    Spacer()

                    // Balance spacing
                    Color.clear.frame(width: 68, height: 1)
                }

                // Mode Tampilan section
                settingsSection(title: "Mode Tampilan") {
                    VStack(spacing: 8) {
                        ForEach(DisplayMode.allCases) { mode in
                            displayModeCard(mode)
                        }
                    }
                }

                // Pengaturan Notch
                settingsSection(title: "Notch Island") {
                    VStack(spacing: 0) {
                        settingsToggleRow(
                            icon: "rectangle.topthird.inset.filled",
                            title: "Tampilkan Pil Notch",
                            subtitle: "Matikan untuk menyembunyikan notch sepenuhnya",
                            isOn: Binding(
                                get: { store.preferences.isNotchEnabled },
                                set: { enabled in
                                    withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                                        store.setShowNotchPill(enabled)
                                    }
                                }
                            )
                        )

                        Divider().overlay(Color.white.opacity(0.07))

                        settingsToggleRow(
                            icon: "cursorarrow.motionlines",
                            title: "Buka Otomatis saat Hover",
                            subtitle: "Arahkan kursor ke notch untuk langsung membuka tugas",
                            isOn: Binding(
                                get: { store.preferences.hoverToOpen },
                                set: { value in
                                    store.updatePreferences { $0.hoverToOpen = value }
                                }
                            )
                        )
                        .opacity(store.preferences.isNotchEnabled ? 1 : 0.45)
                        .disabled(!store.preferences.isNotchEnabled)
                    }
                    .background(Color.notchCard, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.white.opacity(0.07), lineWidth: 1)
                    )
                }

                // Menu Bar & Taskbar
                settingsSection(title: "Menu Bar & Dock") {
                    VStack(spacing: 0) {
                        settingsToggleRow(
                            icon: "number.circle",
                            title: "Jumlah Tugas di Menu Bar",
                            subtitle: "Tampilkan angka sisa tugas di samping ikon bar atas",
                            isOn: Binding(
                                get: { store.preferences.showBadgeCountInMenuBar },
                                set: { value in
                                    store.updatePreferences { $0.showBadgeCountInMenuBar = value }
                                }
                            )
                        )

                        Divider().overlay(Color.white.opacity(0.07))

                        settingsToggleRow(
                            icon: "dock.rectangle",
                            title: "Tampilkan Ikon di Dock",
                            subtitle: "Aktifkan bila ingin ikon TodoNotch muncul juga di Dock bawah",
                            isOn: Binding(
                                get: { store.preferences.showInDock },
                                set: { value in
                                    store.updatePreferences { $0.showInDock = value }
                                }
                            )
                        )
                    }
                    .background(Color.notchCard, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.white.opacity(0.07), lineWidth: 1)
                    )
                }

                // Data & App actions
                settingsSection(title: "Data & Aplikasi") {
                    HStack(spacing: 8) {
                        Button {
                            NSWorkspace.shared.open(store.storageDirectoryURL)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "folder")
                                    .font(.system(size: 11.5))
                                Text("Buka Folder Data")
                                    .font(.system(size: 11.5, weight: .medium))
                            }
                            .foregroundStyle(.white.opacity(0.85))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color.notchCard, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
                            )
                            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            NSApp.terminate(nil)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "power")
                                    .font(.system(size: 11.5))
                                Text("Keluar")
                                    .font(.system(size: 11.5, weight: .semibold))
                            }
                            .foregroundStyle(Color.googleRed)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.googleRed.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
    }

    private func settingsSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(.white.opacity(0.45))
                .padding(.leading, 4)
            content()
        }
    }

    private func displayModeCard(_ mode: DisplayMode) -> some View {
        let selected = store.preferences.displayMode == mode
        let iconName = mode == .notchAndMenuBar ? "macbook.gen2" : "menubar.rectangle"

        return Button {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                store.setDisplayMode(mode)
            }
        } label: {
            HStack(spacing: 11) {
                Image(systemName: iconName)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(selected ? Color.googleBlueLight : .white.opacity(0.55))
                    .frame(width: 28, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(selected ? Color.googleBlue.opacity(0.20) : Color.white.opacity(0.06))
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(mode.title)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(mode.subtitle)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.52))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 4)

                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 16))
                    .foregroundStyle(selected ? Color.googleBlueLight : .white.opacity(0.25))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(selected ? Color.googleBlue.opacity(0.12) : Color.notchCard)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(selected ? Color.googleBlue.opacity(0.55) : Color.white.opacity(0.07), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func settingsToggleRow(
        icon: String,
        title: String,
        subtitle: String,
        isOn: Binding<Bool>
    ) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13))
                .foregroundStyle(Color.googleBlueLight.opacity(0.85))
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.92))
                Text(subtitle)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.48))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .tint(Color.googleBlue)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}
