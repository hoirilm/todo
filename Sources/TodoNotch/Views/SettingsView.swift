import AppKit
import SwiftUI

struct SettingsView: View {
    @Bindable var store: TodoStore
    let palette: AppPalette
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
                        .foregroundStyle(palette.accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(palette.accentFill.opacity(0.14), in: Capsule())
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text("Pengaturan")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)

                    Spacer()

                    Color.clear.frame(width: 68, height: 1)
                }

                // Tema Gelap / Terang / Sistem
                settingsSection(title: "Tema Tampilan") {
                    HStack(spacing: 6) {
                        ForEach(AppTheme.allCases) { theme in
                            themeChip(theme)
                        }
                    }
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

                        Divider().overlay(palette.divider)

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
                    .background(palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(palette.border, lineWidth: 1)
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

                        Divider().overlay(palette.divider)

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
                    .background(palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(palette.border, lineWidth: 1)
                    )
                }

                // Data & Uninstall
                settingsSection(title: "Data & Uninstall") {
                    VStack(spacing: 8) {
                        HStack(spacing: 8) {
                            Button {
                                NSWorkspace.shared.open(store.storageDirectoryURL)
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "folder")
                                        .font(.system(size: 11.5))
                                    Text("Folder Data")
                                        .font(.system(size: 11.5, weight: .medium))
                                }
                                .foregroundStyle(palette.textPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(palette.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(palette.border, lineWidth: 1)
                                )
                                .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)

                            Button {
                                AppUninstaller.confirmAndWipeDataOnly(store: store)
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "eraser")
                                        .font(.system(size: 11.5))
                                    Text("Reset Data")
                                        .font(.system(size: 11.5, weight: .medium))
                                }
                                .foregroundStyle(palette.danger)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(palette.danger.opacity(0.11), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(palette.danger.opacity(0.25), lineWidth: 1)
                                )
                                .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            AppUninstaller.confirmAndUninstallApp(store: store)
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "trash.fill")
                                    .font(.system(size: 11.5))
                                Text("Uninstall TodoNotch & Hapus Semua Data")
                                    .font(.system(size: 11.5, weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(palette.danger, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            NSApp.terminate(nil)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "power")
                                    .font(.system(size: 11))
                                Text("Keluar TodoNotch")
                                    .font(.system(size: 11.5, weight: .medium))
                            }
                            .foregroundStyle(palette.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(palette.subtleFill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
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

    private func themeChip(_ theme: AppTheme) -> some View {
        let selected = store.preferences.theme == theme
        return Button {
            withAnimation(.spring(response: 0.30, dampingFraction: 0.84)) {
                store.setTheme(theme)
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: theme.iconName)
                    .font(.system(size: 12, weight: .medium))
                Text(theme.title)
                    .font(.system(size: 12, weight: selected ? .semibold : .medium))
            }
            .foregroundStyle(selected ? .white : palette.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? palette.accentFill : palette.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(selected ? palette.accentFill : palette.border, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func settingsSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(palette.textMuted)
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
                    .foregroundStyle(selected ? palette.accent : palette.textMuted)
                    .frame(width: 28, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(selected ? palette.accentFill.opacity(0.16) : palette.subtleFill)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(mode.title)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                    Text(mode.subtitle)
                        .font(.system(size: 10.5))
                        .foregroundStyle(palette.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 4)

                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 16))
                    .foregroundStyle(selected ? palette.accent : palette.checkboxRing)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(selected ? palette.accentFill.opacity(0.10) : palette.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(selected ? palette.accentFill.opacity(0.55) : palette.border, lineWidth: 1)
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
                .foregroundStyle(palette.accent)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(palette.textPrimary)
                Text(subtitle)
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .tint(palette.accentFill)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}
