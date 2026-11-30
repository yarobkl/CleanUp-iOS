import SwiftUI
import Photos

struct HomeScreen: View {
    @EnvironmentObject private var store: CleanupStore
    var body: some View {
        ScreenFrame {
            ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("CleanUp").font(.system(size: 34, weight: .bold, design: .rounded)).tracking(-1.2)
                        Text("Faites de la place, simplement.")
                            .font(.system(size: 13)).foregroundStyle(C.muted)
                    }
                    Spacer()
                    Button(action: store.showSettings) {
                        Image(systemName: "gearshape").font(.system(size: 21, weight: .medium))
                            .foregroundStyle(C.ink).frame(width: 44, height: 44)
                    }.accessibilityLabel("Réglages").accessibilityIdentifier("home.settings")
                }
                .padding(.top, 32)
                .padding(.bottom, 24)

                SoftPanel(padding: 22) {
                    VStack(spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8).fill(C.accentLight.opacity(0.55))
                                .frame(width: 52, height: 60).rotationEffect(.degrees(-14))
                            RoundedRectangle(cornerRadius: 8).fill(C.accent.opacity(0.8))
                                .frame(width: 52, height: 60).rotationEffect(.degrees(10))
                            Image(systemName: "photo.on.rectangle.angled")
                                .font(.system(size: 33, weight: .ultraLight))
                                .foregroundStyle(.white)
                        }
                        .frame(height: 88)
                        Text(store.hasAccess ? "\(store.photos.count)" : "—")
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .contentTransition(.numericText())
                        Text("captures d’écran")
                            .font(.system(size: 18, weight: .medium))
                        Rectangle().fill(C.secondarySurface).frame(height: 1).padding(.vertical, 12)
                        HStack(spacing: 14) {
                            Image(systemName: "externaldrive").font(.system(size: 28)).foregroundStyle(C.accent)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(store.hasAccess ? formattedFileSize(store.totalEstimate) : "—")
                                    .font(.system(size: 22, weight: .bold))
                                Text("Taille estimée de vos captures")
                                    .font(.system(size: 12)).foregroundStyle(C.muted)
                            }
                            Spacer()
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                if store.accessStatus == .limited {
                    Text("Accès limité : seules les photos choisies sont visibles.")
                        .font(.system(size: 12)).foregroundStyle(C.delete)
                        .padding(.top, 16)
                }
                if store.hasAccess && store.photos.isEmpty {
                    Text("Aucune capture d’écran accessible pour le moment.")
                        .font(.system(size: 13)).foregroundStyle(C.muted)
                        .padding(.top, 16)
                }
                LocalPrivacyNote().padding(.vertical, 22)
            }
            .padding(.horizontal, 24)
            }
            PrimaryButton(title: "Commencer le tri", symbol: "arrow.right", action: store.begin)
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
        }
    }
}

struct PermissionScreen: View {
    @EnvironmentObject private var store: CleanupStore
    var body: some View {
        ScreenFrame {
            Spacer(minLength: 40)
            ZStack {
                RoundedRectangle(cornerRadius: 28)
                    .fill(C.surface.opacity(0.80)).frame(width: 105, height: 105)
                    .shadow(color: C.accent.opacity(0.17), radius: 25, y: 9)
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 63, weight: .ultraLight))
                    .foregroundStyle(LinearGradient(colors: [C.delete, C.accent, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing))
            }
            .padding(.bottom, 24)
            Text("Accès à vos photos").font(.system(size: 25, weight: .bold))
            Text("Pour retrouver vos captures d’écran, CleanUp a besoin d’un accès à votre photothèque.")
                .font(.system(size: 15)).foregroundStyle(C.muted)
                .multilineTextAlignment(.center).padding(.top, 10)
                .padding(.horizontal, 25)
            SoftPanel(padding: 20) {
                VStack(spacing: 20) {
                    permissionRow("photo.on.rectangle.angled", "Analyser vos captures")
                    permissionRow("trash", "Vous aider à les trier")
                    permissionRow("lock.shield", "Tout reste privé sur votre iPhone")
                }
            }
            .padding(.top, 28)
            Spacer(minLength: 34)
            PrimaryButton(title: "Autoriser l’accès", action: store.requestAccess)
            Button("Plus tard") { store.page = .home }
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(C.accent)
                .frame(height: 46)
                .padding(.top, 6)
        }
        .padding(.horizontal, 24)
    }
    private func permissionRow(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 13) {
            Image(systemName: symbol).foregroundStyle(C.accent).frame(width: 24)
            Text(text).font(.system(size: 13))
            Spacer()
            Image(systemName: "checkmark").foregroundStyle(C.green).fontWeight(.bold)
        }
    }
}

struct AnalysisScreen: View {
    @EnvironmentObject private var store: CleanupStore
    var body: some View {
        ScreenFrame {
            Spacer(minLength: 30)
            ZStack {
                Circle().stroke(C.accentLight.opacity(0.38), lineWidth: 13)
                Circle().trim(from: 0, to: store.progress)
                    .stroke(AngularGradient(colors: [C.accentLight, C.accent], center: .center),
                            style: StrokeStyle(lineWidth: 13, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.15), value: store.progress)
                Text("\(Int(store.progress * 100)) %")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .monospacedDigit()
            }
            .frame(width: 160, height: 160)
            Text("Analyse en cours...").font(.system(size: 25, weight: .bold))
                .padding(.top, 34)
            Text("Nous recherchons toutes vos captures d’écran.")
                .font(.system(size: 14)).foregroundStyle(C.muted)
                .multilineTextAlignment(.center).padding(.top, 10)
            SoftPanel {
                VStack(spacing: 18) {
                    LabelValueRow(icon: "square.stack.3d.up", title: "Captures détectées", value: "\(store.photos.count)")
                    LabelValueRow(icon: "doc.zipper", title: "Taille estimée", value: formattedFileSize(store.totalEstimate))
                }
            }.padding(.top, 30)
            HStack(spacing: 12) {
                ProgressView().tint(C.accent)
                Text("Préparation du tri...").font(.system(size: 13)).foregroundStyle(C.accent)
            }
            .frame(maxWidth: .infinity).frame(height: 58)
            .background(C.accent.opacity(0.05), in: RoundedRectangle(cornerRadius: 20))
            .padding(.top, 18)
            Spacer(minLength: 60)
        }.padding(.horizontal, 24)
    }
}
