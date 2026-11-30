import SwiftUI
import Photos
import UIKit

struct ScreenshotPhoto: View {
    let screenshot: ScreenshotItem
    var contentMode: ContentMode = .fill
    @StateObject private var loader = ScreenshotImageLoader()

    var body: some View {
        GeometryReader { geometry in
            Group {
                if let image = loader.image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: contentMode)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped()
                } else {
                    ZStack {
                        C.secondarySurface
                        ProgressView().tint(C.accent)
                    }
                }
            }
        }
        .task(id: screenshot.id) { loader.load(asset: screenshot.asset) }
        .onDisappear { loader.cancel() }
        .accessibilityLabel("Capture d’écran du \(screenshot.date?.formatted(date: .abbreviated, time: .shortened) ?? "jour inconnu")")
    }
}

struct SortScreen: View {
    @EnvironmentObject private var store: CleanupStore
    @AppStorage("cleanup.haptics") private var enableHaptics = true
    @AppStorage("cleanup.preview") private var previewEnabled = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragOffset: CGSize = .zero

    var body: some View {
        ScreenFrame {
            HeaderBar(title: "Trier vos captures", back: { store.page = .home },
                      trailing: { store.showSettings() })
            VStack(spacing: 6) {
                HStack {
                    Text("\(store.engine.completed + 1) / \(store.engine.total)")
                        .font(.system(size: 13, weight: .medium)).monospacedDigit()
                    Spacer()
                }
                GeometryReader { g in
                    Capsule().fill(C.accent.opacity(0.12))
                        .overlay(alignment: .leading) {
                            Capsule().fill(C.accent)
                                .frame(width: max(5, g.size.width * CGFloat(store.engine.completed) / CGFloat(max(1, store.engine.total))))
                        }
                }.frame(height: 5)
            }
            .padding(.horizontal, 24)
            .padding(.top, 7)
            .padding(.bottom, 16)

            if let screenshot = store.currentItem {
                let protection = store.protectionStatus(for: screenshot.id)
                let canQueue = protection.canQueueDeletion()
                protectionBanner(protection, screenshotID: screenshot.id)
                Spacer(minLength: 8)
                ZStack {
                    RoundedRectangle(cornerRadius: 25).fill(C.accent.opacity(0.06))
                        .frame(maxWidth: 295, maxHeight: 440).offset(x: 8, y: 11)
                    ScreenshotPhoto(screenshot: screenshot)
                        .frame(maxWidth: 295)
                        .frame(maxHeight: 440)
                        .clipShape(RoundedRectangle(cornerRadius: 22))
                        .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.8), lineWidth: 3))
                        .shadow(color: .black.opacity(0.17), radius: 18, y: 10)
                        .overlay(alignment: .leading) {
                            actionOverlay(symbol: "trash", title: "SUPPRIMER", tint: C.red)
                                .opacity(canQueue && dragOffset.width < -15 ? min(1, -dragOffset.width / 75) : 0)
                                .offset(x: -54)
                        }
                        .overlay(alignment: .trailing) {
                            actionOverlay(symbol: "checkmark", title: "CONSERVER", tint: C.green)
                                .opacity(dragOffset.width > 15 ? min(1, dragOffset.width / 75) : 0)
                                .offset(x: 54)
                        }
                        .offset(dragOffset)
                        .rotationEffect(.degrees(Double(dragOffset.width / 19)))
                        .gesture(DragGesture(minimumDistance: 15)
                            .onChanged { dragOffset = ($0.translation.width >= 0 || canQueue) ? $0.translation : .zero }
                            .onEnded { end in
                                if end.translation.width <= -95 && canQueue { choose(.delete, id: screenshot.id) }
                                else if end.translation.width >= 95 { choose(.keep, id: screenshot.id) }
                                else { withAnimation(.spring(response: 0.35, dampingFraction: 0.74)) { dragOffset = .zero } }
                            })
                        .onTapGesture { if previewEnabled { store.showPreview = true } }
                        .accessibilityHint(canQueue ? "Balayez à gauche pour sélectionner ou à droite pour conserver." : "Balayez à droite pour conserver.")
                        .accessibilityAction(named: "Conserver") { choose(.keep, id: screenshot.id) }
                }
                .frame(maxWidth: .infinity)
                .task(id: screenshot.id) { await store.classifyIfNeeded(screenshot) }
                Spacer(minLength: 16)
                HStack(spacing: 30) {
                    circleAction("trash", tint: C.red) { choose(.delete, id: screenshot.id) }
                        .disabled(!canQueue)
                        .opacity(canQueue ? 1 : 0.4)
                        .accessibilityLabel("Sélectionner cette capture pour suppression")
                    circleAction("arrow.uturn.backward", tint: C.ink, pale: true) {
                        if enableHaptics { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
                        store.undo(); dragOffset = .zero
                    }
                    .disabled(store.engine.history.isEmpty)
                    .opacity(store.engine.history.isEmpty ? 0.4 : 1)
                    .accessibilityLabel("Annuler le dernier choix")
                    circleAction("checkmark", tint: C.green) { choose(.keep, id: screenshot.id) }
                        .accessibilityLabel("Conserver cette capture")
                }
                .padding(.bottom, 28)
            } else {
                Spacer()
                ProgressView()
                Spacer()
            }
        }
        .fullScreenCover(isPresented: $store.showPreview) {
            if let current = store.currentItem { PreviewScreen(screenshot: current) }
        }
    }

    @ViewBuilder private func protectionBanner(_ status: CaptureProtection, screenshotID: String) -> some View {
        switch status {
        case .pending:
            Label("Analyse sur l’iPhone…", systemImage: "lock.shield")
                .font(.footnote).foregroundStyle(C.muted)
        case .protected:
            Label("Document détecté · conservé", systemImage: "lock.shield.fill")
                .font(.footnote.weight(.semibold)).foregroundStyle(C.green)
        case .review:
            Button {
                guard store.currentItem?.id == screenshotID else { return }
                store.showPreview = true
            } label: {
                Label("À vérifier · ouvrir l’aperçu", systemImage: "eye")
                    .font(.footnote.weight(.semibold)).foregroundStyle(C.accent)
                    .padding(.vertical, 8)
            }.accessibilityIdentifier("sort.review")
        case .ordinary:
            EmptyView()
        }
    }

    private func actionOverlay(symbol: String, title: String, tint: Color) -> some View {
        VStack(spacing: 9) {
            Image(systemName: symbol).font(.system(size: 24, weight: .bold))
            Text(title).font(.system(size: 10, weight: .bold))
        }
        .foregroundStyle(tint)
        .frame(width: 100, height: 112)
        .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 22))
    }

    private func circleAction(_ symbol: String, tint: Color, pale: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 24, weight: .semibold))
                .foregroundStyle(pale ? C.ink : .white)
                .frame(width: 64, height: 64)
                .background(pale ? C.surface : tint, in: Circle())
                .shadow(color: tint.opacity(pale ? 0.07 : 0.24), radius: 12, y: 5)
        }.buttonStyle(.plain)
    }

    private func choose(_ choice: CleanupChoice, id: String) {
        if enableHaptics { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) {
            dragOffset = .zero
            store.select(choice, id: id)
        }
    }
}

struct PreviewScreen: View {
    @EnvironmentObject private var store: CleanupStore
    let screenshot: ScreenshotItem
    @StateObject private var shareLoader = ScreenshotImageLoader()
    @State private var showingShare = false
    @State private var confirmManualSelection = false

    private var protection: CaptureProtection { store.protectionStatus(for: screenshot.id) }

    var body: some View {
        ScreenFrame {
            HStack {
                Button { store.showPreview = false } label: {
                    Image(systemName: "xmark").font(.system(size: 18, weight: .medium))
                        .frame(width: 44, height: 44)
                }.accessibilityLabel("Fermer l’aperçu")
                Spacer()
                Text("\(store.engine.completed + 1) / \(store.engine.total)")
                    .font(.system(size: 13, weight: .medium))
                Spacer()
                Button { showingShare = true } label: {
                    Image(systemName: "square.and.arrow.up").frame(width: 44, height: 44)
                }
                .disabled(shareLoader.image == nil)
                .accessibilityLabel("Partager cette capture")
            }
            .padding(.horizontal, 15)
            ScreenshotPhoto(screenshot: screenshot, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 22))
                .padding(.horizontal, 20)
                .padding(.top, 6)
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text(screenshot.date?.formatted(date: .abbreviated, time: .shortened) ?? "Date indisponible")
                        .font(.system(size: 13, weight: .medium))
                    Text("Taille estimée : \(formattedFileSize(screenshot.estimatedBytes))")
                        .font(.system(size: 12)).foregroundStyle(C.muted)
                }
                Spacer()
            }.padding(.horizontal, 24).padding(.top, 15)
            HStack(spacing: 12) {
                if protection == .review {
                    Button { confirmManualSelection = true } label: {
                        Text("Sélectionner").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                            .frame(maxWidth: .infinity).frame(height: 52)
                            .background(C.red, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(shareLoader.image == nil)
                    .opacity(shareLoader.image == nil ? 0.4 : 1)
                } else if protection == .ordinary {
                    previewButton("Sélectionner", color: C.red, choice: .delete)
                }
                previewButton("Conserver", color: .green, choice: .keep)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 16)
        }
        .task(id: screenshot.id) { shareLoader.load(asset: screenshot.asset) }
        .alert("Cette capture reste à vérifier", isPresented: $confirmManualSelection) {
            Button("Garder", role: .cancel) {}
            Button("Ajouter à la sélection", role: .destructive) {
                guard shareLoader.image != nil, protection == .review else { return }
                store.showPreview = false
                store.select(.delete, id: screenshot.id, manuallyReviewed: true)
            }
        } message: {
            Text("CleanUp n’a pas pu déterminer si c’est un document. Ajoutez-la uniquement si vous avez vérifié qu’elle peut être supprimée.")
        }
        .sheet(isPresented: $showingShare) {
            if let image = shareLoader.image { ActivityShareSheet(items: [image]) }
        }
    }

    private func previewButton(_ title: String, color: Color, choice: CleanupChoice) -> some View {
        Button {
            store.showPreview = false
            store.select(choice, id: screenshot.id)
        } label: {
            Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                .frame(maxWidth: .infinity).frame(height: 52)
                .background(color, in: Capsule())
        }.buttonStyle(.plain)
    }
}

private struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
