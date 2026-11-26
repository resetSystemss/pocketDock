import PhotosUI
import PocketDockKit
import SwiftUI

/// Editar nombre, imagen y estilo de un botón.
struct ButtonEditorView: View {
    @Environment(DeckStore.self) private var deck
    @Environment(\.dismiss) private var dismiss

    @State private var draft: DockButton
    @State private var photoItem: PhotosPickerItem?

    /// Lado máximo de las imágenes propias, para no inflar el archivo del deck.
    private static let maxImageSide: CGFloat = 256

    init(button: DockButton) {
        _draft = State(initialValue: button)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DockTile(button: draft)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }

                Section("Nombre") {
                    TextField("Nombre", text: $draft.title)
                }

                Section("Imagen") {
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label("Elegir de Fotos", systemImage: "photo")
                    }
                    if draft.customImage != nil {
                        Button("Usar el ícono de la app", systemImage: "arrow.uturn.backward", role: .destructive) {
                            draft.customImage = nil
                        }
                    }
                }

                Section("Estilo") {
                    LookPicker(button: draft, selection: $draft.look)
                    Button("Usar este estilo en todos los botones") {
                        deck.applyLook(draft.look ?? .flat)
                    }
                }
            }
            .navigationTitle("Editar botón")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        deck.update(draft)
                        dismiss()
                    }
                    .disabled(draft.title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self) {
                        draft.customImage = Self.thumbnail(from: data)
                    }
                    photoItem = nil
                }
            }
        }
    }

    /// Recorta la imagen a un cuadrado y la reduce a `maxImageSide`.
    private static func thumbnail(from data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let side = min(image.size.width, image.size.height)
        let target = min(side, maxImageSide)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1

        let rendered = UIGraphicsImageRenderer(size: CGSize(width: target, height: target), format: format).image { _ in
            let scale = target / side
            let drawSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
            let origin = CGPoint(x: (target - drawSize.width) / 2, y: (target - drawSize.height) / 2)
            image.draw(in: CGRect(origin: origin, size: drawSize))
        }
        return rendered.pngData()
    }
}

/// Las cuatro opciones de estilo, mostradas con el botón real.
private struct LookPicker: View {
    let button: DockButton
    @Binding var selection: DockButtonLook?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(DockButtonLook.allCases) { look in
                    let isSelected = (selection ?? .flat) == look
                    Button {
                        selection = look
                    } label: {
                        VStack(spacing: 8) {
                            DockTile(button: preview(look))
                                .allowsHitTesting(false)
                            Text(look.displayName)
                                .font(.caption.weight(isSelected ? .semibold : .regular))
                                .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                        }
                        .padding(8)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 2)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func preview(_ look: DockButtonLook) -> DockButton {
        var copy = button
        copy.look = look
        return copy
    }
}
