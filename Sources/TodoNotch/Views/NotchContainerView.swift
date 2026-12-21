import SwiftUI

struct NotchContainerView: View {
    @Bindable var store: TodoStore
    @Bindable var controller: NotchController
    @Environment(\.colorScheme) private var systemColorScheme

    private var effectiveColorScheme: ColorScheme {
        store.preferences.theme.preferredColorScheme ?? systemColorScheme
    }

    private var palette: AppPalette {
        AppPalette(colorScheme: effectiveColorScheme)
    }

    private var morphAnimation: Animation {
        controller.isExpanded
            ? .spring(response: 0.44, dampingFraction: 0.78)
            : .spring(response: 0.34, dampingFraction: 0.86)
    }

    private var earRadius: CGFloat {
        controller.isExpanded ? 14 : 10
    }

    private var bottomRadius: CGFloat {
        controller.isExpanded ? 24 : 14
    }

    private var hoverNudge: CGFloat {
        (!controller.isExpanded && controller.isHovering) ? 8 : 0
    }

    private var currentWidth: CGFloat {
        let body = controller.isExpanded
            ? controller.metrics.expandedWidth
            : (controller.metrics.collapsedWidth + hoverNudge)
        return body + earRadius * 2
    }

    private var currentHeight: CGFloat {
        controller.isExpanded
            ? controller.metrics.expandedHeight
            : (controller.metrics.collapsedHeight + (controller.isHovering && !controller.isExpanded ? 2 : 0))
    }

    var body: some View {
        let shape = NotchSilhouetteShape(topEarRadius: earRadius, bottomCornerRadius: bottomRadius)

        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                // Collapsed pill stays pitch-black to blend into the hardware notch;
                // expanded surface adapts cleanly to Dark or Light theme.
                shape
                    .fill(
                        LinearGradient(
                            colors: controller.isExpanded
                                ? [palette.notchExpandedTop, palette.surface]
                                : [Color.black, Color.black],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        shape.stroke(
                            controller.isExpanded
                                ? palette.border
                                : (controller.isHovering ? Color.googleBlueLight.opacity(0.32) : Color.white.opacity(0.08)),
                            lineWidth: 1
                        )
                    )
                    .shadow(
                        color: Color.black.opacity(controller.isExpanded ? (palette.isDark ? 0.58 : 0.24) : 0.25),
                        radius: controller.isExpanded ? 20 : 6,
                        x: 0,
                        y: controller.isExpanded ? 11 : 2
                    )

                ZStack(alignment: .top) {
                    if controller.isExpanded {
                        TodoPanelContentView(
                            store: store,
                            isPinned: $controller.isPinned,
                            focusQuickAddToken: controller.focusQuickAddToken,
                            openSettingsToken: controller.openSettingsToken,
                            showsNotchChrome: true,
                            onClose: { controller.collapse(force: true) }
                        )
                        .padding(.horizontal, earRadius)
                        .frame(
                            width: controller.metrics.expandedWidth + earRadius * 2,
                            height: controller.metrics.expandedHeight,
                            alignment: .top
                        )
                        .transition(
                            .asymmetric(
                                insertion: .opacity.combined(with: .scale(scale: 0.94, anchor: .top)),
                                removal: .opacity.combined(with: .scale(scale: 0.96, anchor: .top))
                            )
                        )
                    } else {
                        collapsedPillContent
                            .padding(.horizontal, earRadius)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                controller.expand(interactive: true)
                            }
                            .transition(.opacity)
                    }
                }
                .clipShape(shape)
            }
            .frame(width: currentWidth, height: currentHeight, alignment: .top)
            .contentShape(shape)
            .animation(morphAnimation, value: controller.isExpanded)
            .animation(.spring(response: 0.30, dampingFraction: 0.75), value: controller.isHovering)
            .animation(.easeInOut(duration: 0.22), value: store.preferences.theme)
            .onHover { hovering in
                controller.handleHoverChanged(hovering)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.clear)
        .preferredColorScheme(store.preferences.theme.preferredColorScheme)
    }

    @ViewBuilder
    private var collapsedPillContent: some View {
        let remaining = store.totalIncompleteCount

        if controller.metrics.hasPhysicalNotch {
            HStack(spacing: 0) {
                HStack(spacing: 5) {
                    Image(systemName: remaining == 0 ? "checkmark.circle.fill" : "checklist")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(remaining == 0 ? Color.googleGreen : Color.googleBlueLight)
                }
                .frame(width: 44, alignment: .center)

                Spacer()
                    .frame(width: controller.metrics.physicalNotchWidth)

                HStack(spacing: 4) {
                    if remaining > 0 {
                        Text("\(remaining)")
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Color.googleBlue.opacity(0.92), in: Capsule())
                            .contentTransition(.numericText())
                    } else {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(Color.googleGreen)
                    }
                }
                .frame(width: 44, alignment: .center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(remaining == 0 ? Color.googleGreen : Color.googleBlueLight)

                if let next = store.nextDueTask {
                    Text(next.title)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.92))
                        .lineLimit(1)
                        .truncationMode(.tail)
                } else {
                    Text("Semua selesai")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.72))
                }

                Spacer(minLength: 4)

                if remaining > 0 {
                    Text("\(remaining)")
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 2)
                        .background(Color.googleBlue, in: Capsule())
                        .contentTransition(.numericText())
                } else {
                    Image(systemName: "sparkles")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(Color.googleGreen)
                }
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
