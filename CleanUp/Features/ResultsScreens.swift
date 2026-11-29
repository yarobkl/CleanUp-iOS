import SwiftUI
import UIKit

struct SummaryScreen: View {
    @EnvironmentObject private var store: CleanupStore

    var body: some View {
        ScreenFrame {
            HeaderBar(title: "Récapitulatif", back: store.undo)
            VStack(spacing: 15) {
                summaryCard(symbol: "trash", count: store.deletionItems.count,
                            subtitle: "captures à supprimer", size: store.deletionEstimate,
                            tint: C.delete, fill: C.delete.opacity(0.07))
                summaryCard(symbol: "checkmark.circle.fill", count: store.keptItems.count,
                            subtitle: "captures conservées", size: store.keptEstimate,
                            tint: C.green, fill: C.green.opacity(0.07))
            }.padding(.top, 18)
            VStack(alignment: .leading, spacing: 17) {
                Text("Détail").font(.system(size: 15, weight: .semibold))
                LabelValueRow(icon: "square.stack.3d.up", title: "Captures examinées", value: "\(store.engine.total)")
                LabelValueRow(icon: "trash", title: "Captures à supprimer", value: "\(store.deletionItems.count)", color: C.red)
                LabelValueRow(icon: "checkmark.shield", title: "Captures conservées", value: "\(store.keptItems.count)", color: C.green)
                Text("Les tailles indiquées sont des estimations.")
                    .font(.system(size: 11)).foregroundStyle(C.muted)
            }
            .padding(.top, 25)
            Spacer(minLength: 22)
            PrimaryButton(title: "Continuer", symbol: "arrow.right") {
                if store.deletionItems.isEmpty { store.hasCompletedDeletion = false; store.page = .done }
                else { store.showDeleteConfirmation = true }
            }
            .padding(.bottom, 17)
        }
        .padding(.horizontal, 24)
        .sheet(isPresented: $store.showDeleteConfirmation) {
            DeleteConfirmationSheet()
                .presentationDetents([.height(430)])
                .presentationDragIndicator(.visible)
        }
        .overlay {
            if store.isDeleting {
                ZStack {
                    Color.black.opacity(0.35).ignoresSafeArea()
                    SoftPanel {
                        VStack(spacing: 18) {
                            ProgressView().tint(C.accent)
                            Text("Suppression dans Photos...").font(.system(size: 15, weight: .semibold))
                            Text("Confirmez également l’opération si iOS vous le demande.")
                                .font(.system(size: 12)).foregroundStyle(C.muted)
                                .multilineTextAlignment(.center)
                        }.frame(maxWidth: .infinity)
                    }.padding(.horizontal, 40)
                }
            }
        }
    }

    private func summaryCard(symbol: String, count: Int, subtitle: String,
                             size: Int64, tint: Color, fill: Color) -> some View {
        HStack(spacing: 16) {
            RoundSymbol(symbol: symbol, foreground: tint, background: tint.opacity(0.11))
            VStack(alignment: .leading, spacing: 3) {
                Text("\(count)").font(.system(size: 27, weight: .bold)).foregroundStyle(tint)
                Text(subtitle).font(.system(size: 14))
                Text("(≈ \(formattedFileSize(size)))")
                    .font(.system(size: 12)).foregroundStyle(C.muted)
            }
            Spacer()
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(fill, in: RoundedRectangle(cornerRadius: 26))
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(C.surface.opacity(0.8)))
    }
}

struct DeleteConfirmationSheet: View {
    @EnvironmentObject private var store: CleanupStore
    var body: some View {
        VStack(spacing: 15) {
            RoundSymbol(symbol: "trash", foreground: C.red, background: C.red.opacity(0.08), size: 72)
                .padding(.top, 21)
            Text("Prêt à faire de la place ?")
                .font(.system(size: 22, weight: .bold))
            Text("Vous avez sélectionné \(store.deletionItems.count) captures représentant environ \(formattedFileSize(store.deletionEstimate)).")
                .font(.system(size: 13)).foregroundStyle(C.muted)
                .multilineTextAlignment(.center)
            SoftPanel(padding: 12) {
                VStack(spacing: 12) {
                    LabelValueRow(icon: "trash", title: "À supprimer", value: "\(store.deletionItems.count)", color: C.red)
                    LabelValueRow(icon: "checkmark.circle", title: "À conserver", value: "\(store.keptItems.count)", color: C.green)
                }
            }
            PrimaryButton(title: "Supprimer \(store.deletionItems.count) captures", destructive: true,
                          action: store.executeDeletion)
            Button("Modifier mon dernier choix") {
                store.showDeleteConfirmation = false
                store.undo()
            }
            .font(.system(size: 13, weight: .medium)).foregroundStyle(C.accent)
            .frame(height: 32)
            Button("Annuler") { store.showDeleteConfirmation = false }
                .font(.system(size: 13)).foregroundStyle(C.muted)
            Spacer(minLength: 6)
        }
        .padding(.horizontal, 24)
    }
}

struct FinishedScreen: View {
    @EnvironmentObject private var store: CleanupStore
    @AppStorage("cleanup.confirmationHaptic") private var confirmationHaptic = true
    var body: some View {
        ScreenFrame {
            Spacer(minLength: 30)
            ZStack {
                Circle().fill(C.green.opacity(0.08)).frame(width: 150, height: 150)
                Circle().fill(C.green.opacity(0.17)).frame(width: 125, height: 125)
                Circle().fill(LinearGradient(colors: [.mint, C.green], startPoint: .top, endPoint: .bottom))
                    .frame(width: 91, height: 91)
                Image(systemName: "checkmark").font(.system(size: 45, weight: .bold))
                    .foregroundStyle(.white)
            }
            Text("Tri terminé !").font(.system(size: 28, weight: .bold)).padding(.top, 22)
            Text(store.hasCompletedDeletion ? "Votre photothèque respire déjà mieux." : "Aucune capture n’a été supprimée.")
                .font(.system(size: 14)).foregroundStyle(C.muted)
                .padding(.top, 7)
            SoftPanel {
                VStack(spacing: 19) {
                    LabelValueRow(icon: "square.stack.3d.up", title: "Captures examinées", value: "\(store.engine.total)")
                    LabelValueRow(icon: "checkmark.circle", title: "Captures conservées", value: "\(store.keptItems.count)", color: C.green)
                    LabelValueRow(icon: "trash", title: store.hasCompletedDeletion ? "Captures déplacées vers Supprimées récemment" : "Captures supprimées", value: "\(store.hasCompletedDeletion ? store.deletionItems.count : 0)", color: C.red)
                }
            }
            .padding(.top, 28)
            SoftPanel {
                HStack(spacing: 16) {
                    Image(systemName: "externaldrive").foregroundStyle(C.accent).font(.system(size: 26))
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Jusqu’à \(formattedFileSize(store.hasCompletedDeletion ? store.deletionEstimate : 0))")
                            .font(.system(size: 20, weight: .semibold))
                        Text("à récupérer après suppression définitive (dans 30 jours maximum)")
                            .font(.system(size: 12)).foregroundStyle(C.muted)
                    }
                    Spacer()
                }
            }.padding(.top, 18)
            Spacer(minLength: 18)
            PrimaryButton(title: "Terminer") { store.page = .results }
            Button("Trier d’autres captures") { store.begin() }
                .font(.system(size: 13, weight: .medium)).foregroundStyle(C.accent)
                .frame(height: 42)
        }
        .padding(.horizontal, 24)
        .onAppear { if confirmationHaptic { UINotificationFeedbackGenerator().notificationOccurred(.success) } }
    }
}

struct ResultsScreen: View {
    @EnvironmentObject private var store: CleanupStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var confetti = false
    var body: some View {
        ScreenFrame {
            Spacer(minLength: 30)
            ZStack {
                ForEach(0..<30, id: \.self) { idx in
                    Capsule().fill([C.accent, C.green, C.delete, .orange][idx % 4])
                        .frame(width: CGFloat(4 + idx % 5), height: CGFloat(6 + idx % 7))
                        .rotationEffect(.degrees(Double(idx * 47)))
                        .offset(x: CGFloat((idx * 73) % 280 - 140),
                                y: CGFloat((idx * 37) % 240 - 120))
                        .opacity(confetti ? 0.7 : 0.0)
                }
            }.frame(height: 180)
            Spacer(minLength: 10)
            SoftPanel {
                VStack(spacing: 20) {
                    LabelValueRow(icon: "lock.shield", title: "Captures examinées", value: "\(store.engine.total)")
                    LabelValueRow(icon: "arrow.clockwise", title: "Captures conservées", value: "\(store.keptItems.count)")
                    LabelValueRow(icon: "trash", title: "Captures supprimées", value: "\(store.hasCompletedDeletion ? store.deletionItems.count : 0)")
                }
            }
            SoftPanel {
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: "gearshape.2").font(.system(size: 24)).foregroundStyle(C.accent)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Jusqu’à \(formattedFileSize(store.hasCompletedDeletion ? store.deletionEstimate : 0))")
                            .font(.system(size: 20, weight: .semibold))
                        Text("à récupérer après suppression définitive dans Photos (sous 30 jours)")
                            .font(.system(size: 12)).foregroundStyle(C.muted)
                    }
                    Spacer()
                }
            }.padding(.top, 20)
            Spacer(minLength: 30)
            PrimaryButton(title: "Terminer") { store.finish() }
                .padding(.bottom, 16)
        }
        .padding(.horizontal, 24)
        .onAppear {
            if !reduceMotion { withAnimation(.easeOut(duration: 0.7)) { confetti = true } }
        }
    }
}
