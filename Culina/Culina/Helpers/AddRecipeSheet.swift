import SwiftUI

struct AddRecipeSheet: View {
    let onManual: () -> Void
    let onScan: () -> Void
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(spacing: 32) {
            Text("Rezept hinzufügen")
                .font(.title2.bold())
                .padding(.top)

            HStack(spacing: 48) {
                VStack {
                    Button(action: {
                        onManual()
                        dismiss()
                    }) {
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 88, height: 88)
                            .overlay(Image(systemName: "pencil")
                                        .font(.system(size: 32, weight: .semibold))
                                        .foregroundColor(.white))
                    }
                    Text("Manuell")
                        .font(.body)
                }

                VStack {
                    Button(action: {
                        onScan()
                        dismiss()
                    }) {
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 88, height: 88)
                            .overlay(Image(systemName: "doc.text.viewfinder")
                                        .font(.system(size: 32, weight: .semibold))
                                        .foregroundColor(.white))
                    }
                    Text("Scannen")
                        .font(.body)
                }
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding()
        .presentationDetents([.height(300)])
        .presentationDragIndicator(.visible)
    }
}
