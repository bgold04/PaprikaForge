import Foundation

struct ParsedRecipe {
    var name = ""
    var description = ""
    var servings = ""
    var prepTime = ""
    var cookTime = ""
    var totalTime = ""
    var ingredients = ""
    var directions = ""
    var notes = ""
    var source = ""
    var rawText = ""
}

struct RecipeParser {
    private enum Section {
        case header, ingredients, directions, notes
    }

    func parse(_ rawText: String) -> ParsedRecipe {
        let normalized = normalize(rawText)
        let lines = normalized
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !isPageMarker($0) }

        var recipe = ParsedRecipe(rawText: normalized)
        guard !lines.isEmpty else { return recipe }

        recipe.name = detectTitle(in: lines)

        var section: Section = .header
        var header: [String] = []
        var ingredients: [String] = []
        var directions: [String] = []
        var notes: [String] = []

        for line in lines {
            if isHeading(line, choices: ["ingredient", "ingredients", "what you need", "you will need"]) {
                section = .ingredients
                continue
            }
            if isHeading(line, choices: ["direction", "directions", "instruction", "instructions", "method", "preparation", "procedure", "steps"]) {
                section = .directions
                continue
            }
            if isHeading(line, choices: ["note", "notes", "tips", "cook's notes", "chef's notes"]) {
                section = .notes
                continue
            }

            switch section {
            case .header: header.append(line)
            case .ingredients: ingredients.append(line)
            case .directions: directions.append(line)
            case .notes: notes.append(line)
            }
        }

        header.removeAll { compare($0) == compare(recipe.name) }
        recipe.servings = metadata(["servings", "serves", "yield", "makes"], in: header)
        recipe.prepTime = metadata(["prep time", "preparation time", "prep"], in: header)
        recipe.cookTime = metadata(["cook time", "cooking time", "bake time"], in: header)
        recipe.totalTime = metadata(["total time", "ready in"], in: header)
        recipe.source = metadata(["source", "adapted from"], in: header)
        recipe.description = header.filter { !containsMetadata($0) }.joined(separator: "\n")
        recipe.ingredients = ingredients.joined(separator: "\n")
        recipe.directions = directions.joined(separator: "\n\n")
        recipe.notes = notes.joined(separator: "\n")
        return recipe
    }

    private func normalize(_ text: String) -> String {
        text.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .replacingOccurrences(of: "\u{00A0}", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func detectTitle(in lines: [String]) -> String {
        for line in lines where !containsMetadata(line) {
            if !isHeading(line, choices: ["ingredient", "ingredients", "direction", "directions", "instruction", "instructions", "method", "notes"]) && line.count <= 120 {
                return line
            }
        }
        return lines.first ?? "Untitled Recipe"
    }

    private func isPageMarker(_ line: String) -> Bool {
        let lower = line.lowercased()
        return lower.range(of: #"^page\s+\d+$"#, options: .regularExpression) != nil ||
            lower.range(of: #"^-+\s*page\s+\d+\s*-+$"#, options: .regularExpression) != nil ||
            line.allSatisfy { $0 == "-" }
    }

    private func isHeading(_ line: String, choices: [String]) -> Bool {
        let cleaned = line.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: " \t\n\r:.-"))
        return choices.contains(cleaned)
    }

    private func metadata(_ labels: [String], in lines: [String]) -> String {
        for line in lines {
            let lower = line.lowercased()
            for label in labels {
                guard let range = lower.range(of: label) else { continue }
                let value = String(line[range.upperBound...])
                    .trimmingCharacters(in: CharacterSet(charactersIn: " :–—-\t"))
                if !value.isEmpty { return value }
            }
        }
        return ""
    }

    private func containsMetadata(_ line: String) -> Bool {
        let labels = ["servings", "serves", "yield", "makes", "prep time", "preparation time", "cook time", "cooking time", "bake time", "total time", "ready in", "source", "adapted from"]
        let lower = line.lowercased()
        return labels.contains { lower.contains($0) }
    }

    private func compare(_ value: String) -> String {
        value.lowercased().replacingOccurrences(of: #"[^a-z0-9]+"#, with: "", options: .regularExpression)
    }
}
