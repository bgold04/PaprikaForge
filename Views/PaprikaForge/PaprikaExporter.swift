import Foundation
import CryptoKit
import Compression

enum PaprikaExportError: LocalizedError {
    case jsonEncodingFailed
    case compressionFailed
    case archiveCreationFailed

    var errorDescription: String? {
        switch self {
        case .jsonEncodingFailed:
            return "PaprikaForge could not encode the recipe as Paprika JSON."
        case .compressionFailed:
            return "PaprikaForge could not gzip-compress the Paprika recipe."
        case .archiveCreationFailed:
            return "PaprikaForge could not create the .paprikarecipes archive."
        }
    }
}

struct PaprikaExporter {
    static func export(_ recipe: ParsedRecipe) throws -> URL {
        var paprika: [String: Any] = [
            "created": paprikaTimestamp(),
            "ingredients": recipe.ingredients,
            "rating": 0,
            "difficulty": "",
            "source": recipe.source,
            "categories": [],
            "directions": recipe.directions,
            "total_time": recipe.totalTime,
            "uid": UUID().uuidString.uppercased(),
            "cook_time": recipe.cookTime,

            // This is the native no-photo representation observed in an
            // actual Paprika 3 iPad export.
            "photo_large": NSNull(),
            "image_url": NSNull(),
            "source_url": "",
            "servings": recipe.servings,
            "name": recipe.name.isEmpty ? "Untitled Recipe" : recipe.name,
            "description": recipe.description,
            "photo": NSNull(),
            "prep_time": recipe.prepTime,
            "photo_data": NSNull(),
            "notes": recipe.notes,
            "nutritional_info": "",
            "photo_hash": NSNull(),
            "photos": []
        ]

        paprika["hash"] = try recipeHash(for: paprika)

        guard JSONSerialization.isValidJSONObject(paprika) else {
            throw PaprikaExportError.jsonEncodingFailed
        }

        let jsonData: Data
        do {
            jsonData = try JSONSerialization.data(
                withJSONObject: paprika,
                options: [.sortedKeys]
            )
        } catch {
            throw PaprikaExportError.jsonEncodingFailed
        }

        let compressed = try GzipEncoder.compress(jsonData)

        let safeName = safeFileName(
            recipe.name.isEmpty ? "Recipe" : recipe.name
        )
        let innerName = "\(safeName).paprikarecipe"
        let archiveName = "\(safeName).paprikarecipes"

        let archiveData = try SingleFileZipArchive.make(
            fileName: innerName,
            contents: compressed
        )

        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(archiveName)

        do {
            try archiveData.write(to: outputURL, options: .atomic)
        } catch {
            throw PaprikaExportError.archiveCreationFailed
        }

        return outputURL
    }

    private static func recipeHash(for paprika: [String: Any]) throws -> String {
        var hashSource = paprika
        hashSource.removeValue(forKey: "hash")

        guard JSONSerialization.isValidJSONObject(hashSource) else {
            throw PaprikaExportError.jsonEncodingFailed
        }

        let data = try JSONSerialization.data(
            withJSONObject: hashSource,
            options: [.sortedKeys]
        )

        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02X", $0) }.joined()
    }

    private static func paprikaTimestamp() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: Date())
    }

    private static func safeFileName(_ value: String) -> String {
        let forbidden = CharacterSet(charactersIn: "/\\:*?\"<>|")
        let cleaned = value
            .components(separatedBy: forbidden)
            .joined(separator: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return cleaned.isEmpty ? "Recipe" : cleaned
    }
}

private enum GzipEncoder {
    static func compress(_ input: Data) throws -> Data {
        let zlibData = try zlibCompress(input)
        let deflatePayload = stripZlibWrapperIfPresent(zlibData)

        var output = Data([
            0x1F, 0x8B,       // gzip magic
            0x08,             // deflate
            0x00,             // flags
            0x00, 0x00, 0x00, 0x00, // mtime = 0
            0x00,             // extra flags
            0x03              // Unix
        ])

        output.append(deflatePayload)
        output.appendLittleEndian(CRC32.checksum(input))
        output.appendLittleEndian(UInt32(truncatingIfNeeded: input.count))

        return output
    }

    private static func zlibCompress(_ input: Data) throws -> Data {
        if input.isEmpty {
            return Data([0x78, 0x9C, 0x03, 0x00, 0x00, 0x00, 0x00, 0x01])
        }

        var destinationSize = max(input.count + 256, input.count * 2)

        for _ in 0..<8 {
            var destination = Data(count: destinationSize)

            let encodedSize = destination.withUnsafeMutableBytes { destinationBuffer in
                input.withUnsafeBytes { sourceBuffer in
                    compression_encode_buffer(
                        destinationBuffer.bindMemory(to: UInt8.self).baseAddress!,
                        destinationSize,
                        sourceBuffer.bindMemory(to: UInt8.self).baseAddress!,
                        input.count,
                        nil,
                        COMPRESSION_ZLIB
                    )
                }
            }

            if encodedSize > 0 {
                destination.count = encodedSize
                return destination
            }

            destinationSize *= 2
        }

        throw PaprikaExportError.compressionFailed
    }

    private static func stripZlibWrapperIfPresent(_ data: Data) -> Data {
        guard data.count >= 6 else {
            return data
        }

        let bytes = [UInt8](data)
        let cmf = UInt16(bytes[0])
        let flg = UInt16(bytes[1])

        let looksLikeZlib =
            (cmf & 0x0F) == 8 &&
            ((cmf << 8) + flg) % 31 == 0

        guard looksLikeZlib else {
            return data
        }

        return data.subdata(in: 2..<(data.count - 4))
    }
}

private enum SingleFileZipArchive {
    static func make(fileName: String, contents: Data) throws -> Data {
        guard let nameData = fileName.data(using: .utf8) else {
            throw PaprikaExportError.archiveCreationFailed
        }

        let crc = CRC32.checksum(contents)
        let size = UInt32(truncatingIfNeeded: contents.count)
        let nameLength = UInt16(truncatingIfNeeded: nameData.count)

        var output = Data()

        let localHeaderOffset = UInt32(output.count)

        // Local file header.
        output.appendLittleEndian(UInt32(0x04034B50))
        output.appendLittleEndian(UInt16(20))
        output.appendLittleEndian(UInt16(0))
        output.appendLittleEndian(UInt16(0)) // stored
        output.appendLittleEndian(UInt16(0))
        output.appendLittleEndian(UInt16(0))
        output.appendLittleEndian(crc)
        output.appendLittleEndian(size)
        output.appendLittleEndian(size)
        output.appendLittleEndian(nameLength)
        output.appendLittleEndian(UInt16(0))
        output.append(nameData)
        output.append(contents)

        let centralDirectoryOffset = UInt32(output.count)

        // Central directory header.
        output.appendLittleEndian(UInt32(0x02014B50))
        output.appendLittleEndian(UInt16(20))
        output.appendLittleEndian(UInt16(20))
        output.appendLittleEndian(UInt16(0))
        output.appendLittleEndian(UInt16(0)) // stored
        output.appendLittleEndian(UInt16(0))
        output.appendLittleEndian(UInt16(0))
        output.appendLittleEndian(crc)
        output.appendLittleEndian(size)
        output.appendLittleEndian(size)
        output.appendLittleEndian(nameLength)
        output.appendLittleEndian(UInt16(0))
        output.appendLittleEndian(UInt16(0))
        output.appendLittleEndian(UInt16(0))
        output.appendLittleEndian(UInt16(0))
        output.appendLittleEndian(UInt32(0))
        output.appendLittleEndian(localHeaderOffset)
        output.append(nameData)

        let centralDirectorySize =
            UInt32(output.count) - centralDirectoryOffset

        // End of central directory.
        output.appendLittleEndian(UInt32(0x06054B50))
        output.appendLittleEndian(UInt16(0))
        output.appendLittleEndian(UInt16(0))
        output.appendLittleEndian(UInt16(1))
        output.appendLittleEndian(UInt16(1))
        output.appendLittleEndian(centralDirectorySize)
        output.appendLittleEndian(centralDirectoryOffset)
        output.appendLittleEndian(UInt16(0))

        return output
    }
}

private enum CRC32 {
    private static let table: [UInt32] = {
        (0..<256).map { index in
            var value = UInt32(index)

            for _ in 0..<8 {
                if value & 1 == 1 {
                    value = 0xEDB88320 ^ (value >> 1)
                } else {
                    value >>= 1
                }
            }

            return value
        }
    }()

    static func checksum(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFFFFFF

        for byte in data {
            let index = Int((crc ^ UInt32(byte)) & 0xFF)
            crc = table[index] ^ (crc >> 8)
        }

        return crc ^ 0xFFFFFFFF
    }
}

private extension Data {
    mutating func appendLittleEndian(_ value: UInt16) {
        append(UInt8(truncatingIfNeeded: value))
        append(UInt8(truncatingIfNeeded: value >> 8))
    }

    mutating func appendLittleEndian(_ value: UInt32) {
        append(UInt8(truncatingIfNeeded: value))
        append(UInt8(truncatingIfNeeded: value >> 8))
        append(UInt8(truncatingIfNeeded: value >> 16))
        append(UInt8(truncatingIfNeeded: value >> 24))
    }
}
