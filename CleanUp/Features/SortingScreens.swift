import AVKit
import Photos
import SwiftUI
import UIKit

struct MediaPhoto: View {
    let asset: PHAsset
    var alignmentMode: ContentMode = .fit
    @StateObject private var loader = MediaImageLoader()

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                C.secondarySurface
                if let image = loader.image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: alignmentMode)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped()
                } else if loader.isUnavailable {
                    VStack(spacing: 8) {
                        Image(systemName: "photo.badge.exclamationmark")
                        Text("Aperçu indisponible").font(.caption)
                    }
                    .foregroundStyle(C.muted)
                } else {
                    ProgressView().tint(C.accent)
                }
            }
        }
        .task(id: asset.localIdentifier) { loader.load(asset: asset) }
        .onDisappear { loader.cancel() }
    }
}

struct SortScreen: View {
    @EnvironmentObject private var store: CleanupStore
    @AppStorage("cleanup.haptics") private var enableHaptics = true
    @AppStorage("cleanup.preview") private var previewOnCardTap = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var offset: CGFloat = 0
    let motion: Namespace.ID

    var body: some View {
        ScreenFrame {
            HeaderBar(title: store.category.title, back: { store.finish(animated: !reduceMotion) },
                      trailing: { store.showSettings() }, trailingSymbol: "gearshape")
            if let item = store.currentItem {
                let protection = store.protectionStatus(for: item.id)
                let canQueue = protection.canQueueDeletion()
                VStack(spacing: 12) {
                    HStack {
                        Text("\(store.engine.completed + 1) sur \(store.engine.total)")
                            .font(.subheadline.monospacedDigit().weight(.semibold))
                            .accessibilityIdentifier("sort.progress")
                        Spacer()
                        Text(store.category == .largeVideos ? formattedFileSize(item.bytes) :
                                (item.date?.formatted(date: .abbreviated, time: .omitted) ?? "Date inconnue"))
                            .font(.caption)
                            .foregroundStyle(C.muted)
                    }
                    ProgressView(value: Double(store.engine.completed), total: Double(max(1, store.engine.total)))
                        .tint(store.category.tint).accessibilityHidden(true)
                    mediaCard(item, canQueue: canQueue)
                        .task(id: item.id) { await store.classifyIfNeeded(item) }
                    protectionBanner(protection, item: item)
                        .frame(minHeight: 44)
                    HStack(spacing: 20) {
                        tile("trash", title: "Sélectionner", tint: C.red, enabled: canQueue, id: "sort.delete") {
                            choose(.delete, id: item.id)
                        }
                        tile("arrow.uturn.backward", title: "Annuler", tint: C.ink, enabled: !store.engine.history.isEmpty, id: "sort.undo") {
                            if enableHaptics { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
                            store.undo()
                            offset = 0
                        }
                        tile("checkmark", title: "Conserver", tint: C.green, id: "sort.keep") {
                            choose(.keep, id: item.id)
                        }
                    }
                    .padding(.bottom, 17)
                }
                .padding(.horizontal, 22)
                .padding(.top, 12)
            }
        }
        .fullScreenCover(isPresented: $store.showPreview) {
            if let item = store.currentItem { PreviewScreen(item: item) }
        }
    }

    private func mediaCard(_ item: MediaItem, canQueue: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24).fill(item.category.tint.opacity(0.10))
                .offset(x: 7, y: 7)
                .accessibilityHidden(true)
            MediaPhoto(asset: item.asset)
                .id(item.id)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .padding(8)
                .overlay(alignment: .bottomTrailing) {
                    if item.category == .largeVideos {
                        Label(videoDuration(item.asset.duration), systemImage: "play.fill")
                            .font(.caption.weight(.bold)).foregroundStyle(.white)
                            .padding(8).background(.black.opacity(0.75), in: Capsule())
                            .padding(15)
                    }
                }
                .background {
                    CategorySurface(category: item.category, motion: motion)
                }
                .overlay(alignment: offset >= 0 ? .topTrailing : .topLeading) {
                    if abs(offset) > 20 {
                        Text(offset >= 0 ? "CONSERVER" : "SÉLECTIONNER")
                            .font(.caption2.weight(.heavy))
                            .foregroundStyle(offset >= 0 ? C.green : C.red)
                            .padding(10).background(C.surface, in: Capsule())
                            .padding(14).accessibilityHidden(true)
                    }
                }
                .offset(x: reduceMotion ? 0 : offset)
                .rotationEffect(.degrees(reduceMotion ? 0 : Double(offset / 25)))
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 17)
                    .onChanged { value in
                        let horizontal = value.translation.width
                        offset = horizontal > 0 || canQueue ? horizontal : 0
                    }
                    .onEnded { value in
                        let distance = value.translation.width
                        if distance >= 88 { choose(.keep, id: item.id) }
                        else if distance <= -88 && canQueue { choose(.delete, id: item.id) }
                        else { withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.77)) { offset = 0 } }
                    })
                .onTapGesture {
                    if previewOnCardTap { store.showPreview = true }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(item.category.title)
                .accessibilityHint(canQueue ? "Balayez à gauche pour sélectionner ou à droite pour conserver." : "Balayez à droite pour conserver.")
                .accessibilityAction(named: "Ouvrir l’aperçu") { store.showPreview = true }
                .accessibilityAction(named: "Conserver") { choose(.keep, id: item.id) }
        }
        .frame(maxWidth: 350)
        .frame(maxWidth: .infinity, minHeight: 150, maxHeight: .infinity)
    }

    @ViewBuilder private func protectionBanner(_ status: CaptureProtection, item: MediaItem) -> some View {
        switch status {
        case .pending:
            Label("Analyse sur l’iPhone…", systemImage: "lock.shield")
                .font(.footnote.weight(.medium)).foregroundStyle(C.muted)
        case .protected:
            Label(item.asset.isFavorite ? "Favori protégé" : "Document détecté · conservé",
                  systemImage: "lock.shield.fill")
                .font(.footnote.weight(.semibold)).foregroundStyle(C.green)
        case .review, .ordinary:
            Button {
                guard store.currentItem?.id == item.id else { return }
                store.showPreview = true
            } label: {
                Label(item.category == .similar ? "Comparer les deux photos" :
                        (status == .review ? "À vérifier · ouvrir l’aperçu" : "Ouvrir l’aperçu"),
                      systemImage: item.category == .largeVideos ? "play.circle" : "eye")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(C.accent)
                    .frame(minHeight: 44)
            }.accessibilityIdentifier("sort.preview")
        }
    }

    private func tile(_ symbol: String, title: String, tint: Color, enabled: Bool = true, id: String,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                RoundSymbol(symbol: symbol, foreground: tint, background: tint.opacity(0.11), size: 53)
                Text(title).font(.caption.weight(.medium)).foregroundStyle(tint)
            }.frame(maxWidth: .infinity, minHeight: 73)
        }
        .buttonStyle(.plain)
        .disabled(!enabled).opacity(enabled ? 1 : 0.42)
        .accessibilityIdentifier(id)
    }

    private func choose(_ choice: CleanupChoice, id: String) {
        if enableHaptics { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.17)) {
            offset = 0
            store.select(choice, id: id)
        }
    }
}

struct PreviewScreen: View {
    @EnvironmentObject private var store: CleanupStore
    let item: MediaItem
    @StateObject private var candidateLoader = MediaImageLoader()
    @StateObject private var referenceLoader = MediaImageLoader()
    @State private var confirmManualSelection = false
    @State private var player: AVPlayer?
    @State private var unavailable = false

    private var protection: CaptureProtection { store.protectionStatus(for: item.id) }

    var body: some View {
        ScreenFrame {
            HStack {
                Button { store.showPreview = false } label: {
                    Image(systemName: "xmark").font(.system(size: 18, weight: .medium))
                        .frame(width: 44, height: 44)
                }.accessibilityLabel("Fermer l’aperçu")
                Spacer()
                Text(item.category == .similar ? "Comparer" : "Aperçu").font(.headline)
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }.padding(.horizontal, 12)

            Group {
                switch item.category {
                case .largeVideos:
                    if let player { VideoPlayer(player: player) }
                    else if unavailable {
                        ContentUnavailableView("Vidéo indisponible", systemImage: "video.slash",
                                               description: Text("Le fichier local n’est plus disponible."))
                    } else { ProgressView("Préparation de la vidéo…") }
                case .similar:
                    VStack(spacing: 16) {
                        comparisonPanel("Référence conservée", loader: referenceLoader, symbol: "checkmark.shield")
                        comparisonPanel("Photo à vérifier", loader: candidateLoader, symbol: "eye")
                    }
                case .screenshots:
                    MediaPhoto(asset: item.asset)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 20)
            .padding(.top, 8)

            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text(item.date?.formatted(date: .abbreviated, time: .shortened) ?? "Date indisponible")
                        .font(.subheadline.weight(.medium))
                    Text(item.category == .largeVideos ?
                         "\(formattedFileSize(item.bytes)) · \(videoDuration(item.asset.duration))" :
                            "Taille estimée : \(formattedFileSize(item.bytes))")
                        .font(.footnote).foregroundStyle(C.muted)
                }
                Spacer()
            }.padding(.horizontal, 24).padding(.top, 10)
            HStack(spacing: 12) {
                if protection == .review {
                    previewButton("Sélectionner", tint: C.red, enabled: reviewReady) {
                        confirmManualSelection = true
                    }
                } else if protection == .ordinary {
                    previewButton("Sélectionner", tint: C.red,
                                  enabled: item.category != .largeVideos || player != nil) { finish(.delete) }
                }
                previewButton("Conserver", tint: C.green) { finish(.keep) }
            }
            .padding(.horizontal, 20).padding(.vertical, 16)
        }
        .task(id: item.id) {
            switch item.category {
            case .screenshots: candidateLoader.load(asset: item.asset)
            case .similar:
                candidateLoader.load(asset: item.asset, size: CGSize(width: 1000, height: 750))
                if let reference = item.reference {
                    referenceLoader.load(asset: reference, size: CGSize(width: 1000, height: 750))
                }
            case .largeVideos:
                if let video = await PhotoLibraryService().localVideoAsset(for: item.asset), !Task.isCancelled {
                    player = AVPlayer(playerItem: AVPlayerItem(asset: video))
                } else if !Task.isCancelled { unavailable = true }
            }
        }
        .onDisappear {
            candidateLoader.cancel()
            referenceLoader.cancel()
            player?.pause()
        }
        .alert(item.category == .similar ? "Sélectionner cette photo ?" : "Cette capture reste à vérifier",
               isPresented: $confirmManualSelection) {
            Button("Retour", role: .cancel) {}
            Button("Ajouter à la sélection", role: .destructive) {
                guard reviewReady, protection == .review else { return }
                finish(.delete, reviewed: true)
            }
        } message: {
            Text(item.category == .similar ?
                 "CleanUp a repéré une ressemblance, pas un doublon certain. La photo de référence restera dans Photos." :
                    "CleanUp n’a pas pu déterminer si c’est un document. Ajoutez-la uniquement si vous avez vérifié qu’elle peut être supprimée.")
        }
    }

    private var reviewReady: Bool {
        candidateLoader.hasReviewImage && (item.category != .similar || referenceLoader.hasReviewImage)
    }

    private func comparisonPanel(_ title: String, loader: MediaImageLoader, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol).font(.caption.weight(.semibold)).foregroundStyle(C.ink)
            ZStack {
                C.secondarySurface
                if let image = loader.image { Image(uiImage: image).resizable().scaledToFit() }
                else if loader.isUnavailable { Text("Photo indisponible").font(.footnote) }
                else { ProgressView() }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    private func finish(_ choice: CleanupChoice, reviewed: Bool = false) {
        store.showPreview = false
        store.select(choice, id: item.id, manuallyReviewed: reviewed)
    }

    private func previewButton(_ title: String, tint: Color, enabled: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(tint, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!enabled).opacity(enabled ? 1 : 0.4)
    }
}

private func videoDuration(_ duration: TimeInterval) -> String {
    let seconds = duration.isFinite ? Int(max(0, min(duration, Double(Int32.max)))) : 0
    return seconds >= 3600 ?
        String(format: "%d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60) :
        String(format: "%d:%02d", seconds / 60, seconds % 60)
}
