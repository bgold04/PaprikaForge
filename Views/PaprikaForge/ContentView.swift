import SwiftUI

struct ContentView: View {
    @State private var showingScanner = false
    @State private var scannedImages: [UIImage] = []

    @State private var recognizedText = ""
    @State private var isRecognizingText = false
    @State private var recognitionError: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if scannedImages.isEmpty {
                    emptyState
                } else {
                    scannedRecipeView
                }
            }
            .padding()
            .navigationTitle("PaprikaForge")
            .toolbar {
                if !scannedImages.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Scan Again") {
                            resetRecipe()
                            showingScanner = true
                        }
                    }
                }
            }
            .fullScreenCover(isPresented: $showingScanner) {
                DocumentScannerView(scannedImages: $scannedImages)
                    .ignoresSafeArea()
            }
            .onChange(of: scannedImages.count) {
                guard !scannedImages.isEmpty else {
                    return
                }

                Task {
                    await performOCR()
                }
            }
            .alert(
                "Text Recognition Failed",
                isPresented: Binding(
                    get: { recognitionError != nil },
                    set: { newValue in
                        if !newValue {
                            recognitionError = nil
                        }
                    }
                )
            ) {
                Button("OK", role: .cancel) {
                    recognitionError = nil
                }
            } message: {
                Text(recognitionError ?? "An unknown error occurred.")
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 30) {
            Spacer()

            Image(systemName: "doc.viewfinder")
                .font(.system(size: 90))
                .foregroundStyle(.orange)

            VStack(spacing: 8) {
                Text("PaprikaForge")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("Scan printed recipes and prepare them for Paprika.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                showingScanner = true
            } label: {
                Label("Scan Recipe", systemImage: "camera.fill")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            .padding(.horizontal, 40)

            Spacer()

            Text("Version 0.3")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var scannedRecipeView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(
                scannedImages.count == 1
                ? "1 scanned page"
                : "\(scannedImages.count) scanned pages"
            )
            .font(.headline)

            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(scannedImages.indices, id: \.self) { index in
                        Image(uiImage: scannedImages[index])
                            .resizable()
                            .scaledToFit()
                            .frame(height: 140)
                            .clipShape(
                                RoundedRectangle(cornerRadius: 10)
                            )
                            .shadow(radius: 2)
                    }
                }
                .padding(.vertical, 4)
            }

            Divider()

            HStack {
                Text("Recognized Text")
                    .font(.title2)
                    .fontWeight(.semibold)

                Spacer()

                if isRecognizingText {
                    ProgressView()
                }
            }

            if isRecognizingText && recognizedText.isEmpty {
                Spacer()

                HStack {
                    Spacer()

                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Reading recipe...")
                            .foregroundStyle(.secondary)
                    }

                    Spacer()
                }

                Spacer()
            } else {
                TextEditor(text: $recognizedText)
                    .font(.body.monospaced())
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .padding(8)
                    .background {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(.secondary.opacity(0.08))
                    }
            }

            HStack {
                Button("Start Over", role: .destructive) {
                    resetRecipe()
                }

                Spacer()

                Button {
                    Task {
                        await performOCR()
                    }
                } label: {
                    Label("Run OCR Again", systemImage: "text.viewfinder")
                }
                .disabled(isRecognizingText)
            }
        }
    }

    @MainActor
    private func performOCR() async {
        guard !scannedImages.isEmpty else {
            return
        }

        isRecognizingText = true
        recognitionError = nil

        do {
            recognizedText = try await RecipeOCRService.recognizeText(
                in: scannedImages
            )
        } catch {
            recognitionError = error.localizedDescription
        }

        isRecognizingText = false
    }

    private func resetRecipe() {
        scannedImages = []
        recognizedText = ""
        recognitionError = nil
        isRecognizingText = false
    }
}

#Preview {
    ContentView()
}
