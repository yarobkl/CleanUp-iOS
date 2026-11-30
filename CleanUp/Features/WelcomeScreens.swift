import SwiftUI
import Photos
import UIKit

struct HomeScreen: View {
    @EnvironmentObject private var store: CleanupStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let motion: Namespace.ID

    var body: some View {
        ScreenFrame {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("CleanUp Photos")
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .foregroundStyle(C.accent).textCase(.uppercase).tracking(1.7)
                            Text("Faites de la place, simplement.")
                                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                                .foregroundStyle(C.ink).fixedSize(horizontal: false, vertical: true)
                                .accessibilityAddTraits(.isHeader)
                        }
                        Spacer(minLength: 12)
                        Button(action: store.showSettings) {
                            RoundSymbol(symbol: "gearshape", foreground: C.ink, background: C.surface, size: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Réglages").accessibilityIdentifier("home.settings")
                    }
                    Text("Retrouvez ce qui compte dans votre photothèque.")
                        .font(.subheadline).foregroundStyle(C.muted)

                    ForEach(MediaCategory.allCases) { category in
                        categoryButton(category)
                    }
                    if store.accessStatus == .limited {
                        Text("Accès limité : seules les photos et vidéos autorisées dans iOS sont prises en compte.")
                            .font(.footnote).foregroundStyle(C.muted)
                    }
                    LocalPrivacyNote().padding(.vertical, 8)
                }
                .padding(.horizontal, 22)
                .padding(.top, 20)
                .padding(.bottom, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private func categoryButton(_ category: MediaCategory) -> some View {
        let count = store.counts[category]
        let waiting = store.pendingCategory == category
        return Button {
            store.begin(category, animated: !reduceMotion)
        } label: {
            HStack(spacing: 13) {
                RoundSymbol(symbol: category.symbol, foreground: category.tint,
                            background: category.tint.opacity(0.13), size: 48)
                VStack(alignment: .leading, spacing: 4) {
                    Text(category.title).font(.headline).foregroundStyle(C.ink)
                    Text(category.subtitle).font(.caption).foregroundStyle(C.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 3)
                if waiting {
                    ProgressView().tint(category.tint)
                        .accessibilityLabel("Analyse sur l’iPhone en cours")
                } else {
                    if let count {
                        Text(count, format: .number).font(.subheadline.weight(.semibold))
                            .foregroundStyle(category.tint)
                            .padding(.horizontal, 9).padding(.vertical, 5)
                            .background(category.tint.opacity(0.10), in: Capsule())
                            .contentTransition(reduceMotion ? .identity : .numericText())
                            .accessibilityLabel("\(count) à revoir")
                    } else if store.hasAccess {
                        ProgressView().controlSize(.small).tint(category.tint)
                            .accessibilityLabel("Comptage en cours")
                    }
                    Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(category.tint)
                        .accessibilityHidden(true)
                }
            }
            .padding(15)
            .frame(maxWidth: .infinity, minHeight: 89)
            .background {
                CategorySurface(category: category, motion: motion)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("home.category.\(category.rawValue)")
    }
}

struct PermissionScreen: View {
    @EnvironmentObject private var store: CleanupStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScreenFrame {
            ScrollView {
                VStack(spacing: 20) {
                    RoundSymbol(symbol: "photo.on.rectangle.angled", foreground: C.accent,
                                background: C.accentLight.opacity(0.32), size: 103)
                        .accessibilityHidden(true)
                    Text("Accès à vos photos").font(.largeTitle.bold()).multilineTextAlignment(.center)
                    Text("CleanUp a besoin de votre permission pour retrouver les photos et vidéos que vous voulez trier.")
                        .font(.body).foregroundStyle(C.muted).multilineTextAlignment(.center)
                    SoftPanel(padding: 20) {
                        VStack(spacing: 20) {
                            LabelValueRow(icon: "photo.on.rectangle", title: "Captures, photos et vidéos", value: "")
                            LabelValueRow(icon: "hand.raised", title: "Rien n’est supprimé sans vous", value: "")
                            LabelValueRow(icon: "lock.shield", title: "Analyse sur votre iPhone", value: "")
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 30)
            }
            .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: 9) {
                if store.accessStatus == .denied || store.accessStatus == .restricted {
                    PrimaryButton(title: "Ouvrir Réglages") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                } else {
                    PrimaryButton(title: "Autoriser l’accès") { store.requestAccess(animated: !reduceMotion) }
                }
                Button("Plus tard") { store.finish() }
                    .font(.subheadline.weight(.medium)).frame(minHeight: 44).foregroundStyle(C.accent)
            }
            .padding(.horizontal, 24).padding(.bottom, 10)
        }
    }
}

struct EmptyCategoryScreen: View {
    @EnvironmentObject private var store: CleanupStore

    var body: some View {
        ScreenFrame {
            HeaderBar(title: store.category.title, back: { store.finish() })
            Spacer(minLength: 16)
            RoundSymbol(symbol: store.category.symbol, foreground: store.category.tint,
                        background: store.category.tint.opacity(0.15), size: 90)
            Text("Rien à trier ici").font(.system(.largeTitle, design: .rounded).bold()).padding(.top, 23)
            Text(store.category.detail).font(.body).foregroundStyle(C.muted)
                .multilineTextAlignment(.center).padding(16)
            if store.accessStatus == .limited {
                Text("Votre accès à la photothèque est limité.")
                    .font(.caption).foregroundStyle(C.muted)
            }
            Spacer(minLength: 16)
            PrimaryButton(title: "Retour à l’accueil") { store.finish() }
                .padding(.bottom, 16)
        }
        .padding(.horizontal, 24)
    }
}
