import Foundation

/// Converts raw input into tokens using the locale's separators and the
/// feature set's operator symbols.
nonisolated struct MathLexer: Sendable {
    private let operatorSymbols: [(symbol: String, characters: [Character])]
    private let locale: CalculationLocale

    init(featureSet: MathFeatureSet, locale: CalculationLocale) {
        self.operatorSymbols = featureSet.operatorSymbols.map { symbol in
            (symbol, Array(symbol))
        }
        self.locale = locale
    }

    func tokenize(_ input: String) throws -> [MathToken] {
        let characters = Array(Self.normalizedSymbols(input))
        var tokens: [MathToken] = []
        var index = 0

        while index < characters.count {
            let character = characters[index]

            if character.isWhitespace {
                index += 1
                continue
            }

            if let (value, nextIndex) = scanNumber(in: characters, at: index) {
                tokens.append(MathToken(kind: .number(value), position: index))
                index = nextIndex
                continue
            }

            if isIdentifierStart(character) {
                let start = index
                index += 1
                while index < characters.count, isIdentifierContinuation(characters[index]) {
                    index += 1
                }
                let identifier = String(characters[start..<index]).lowercased()
                tokens.append(MathToken(kind: .identifier(identifier), position: start))
                continue
            }

            switch character {
            case "(":
                tokens.append(MathToken(kind: .leftParen, position: index))
                index += 1
                continue
            case ")":
                tokens.append(MathToken(kind: .rightParen, position: index))
                index += 1
                continue
            default:
                break
            }

            if character == locale.argumentSeparator {
                tokens.append(MathToken(kind: .argumentSeparator, position: index))
                index += 1
                continue
            }

            if let symbol = matchingOperator(at: index, in: characters) {
                tokens.append(MathToken(kind: .operatorSymbol(symbol), position: index))
                index += symbol.count
                continue
            }

            throw MathSyntaxError.unexpectedCharacter(character, position: index)
        }

        tokens.append(MathToken(kind: .end, position: characters.count))
        return tokens
    }

    private func scanNumber(in characters: [Character], at start: Int) -> (Double, Int)? {
        guard start < characters.count else { return nil }

        let first = characters[start]
        let startsWithSeparator = first == locale.decimalSeparator
            && start + 1 < characters.count
            && isASCIIDigit(characters[start + 1])
        guard isASCIIDigit(first) || startsWithSeparator else { return nil }

        var index = start
        while index < characters.count, isASCIIDigit(characters[index]) {
            index += 1
        }

        if index < characters.count,
           characters[index] == locale.decimalSeparator,
           index + 1 < characters.count,
           isASCIIDigit(characters[index + 1]) {
            index += 1
            while index < characters.count, isASCIIDigit(characters[index]) {
                index += 1
            }
        }

        if index < characters.count, (characters[index] == "e" || characters[index] == "E") {
            var lookahead = index + 1
            if lookahead < characters.count,
               (characters[lookahead] == "+" || characters[lookahead] == "-") {
                lookahead += 1
            }
            let exponentDigitsStart = lookahead
            while lookahead < characters.count, isASCIIDigit(characters[lookahead]) {
                lookahead += 1
            }
            if lookahead > exponentDigitsStart {
                index = lookahead
            }
        }

        let rawNumber = String(characters[start..<index])
            .replacingOccurrences(
                of: String(locale.decimalSeparator),
                with: ".",
                options: [],
                range: nil
            )
        let normalizedNumber = rawNumber.hasPrefix(".") ? "0" + rawNumber : rawNumber

        guard let value = Double(normalizedNumber) else {
            return nil
        }
        return (value, index)
    }

    private func matchingOperator(at index: Int, in characters: [Character]) -> String? {
        for candidate in operatorSymbols {
            let candidateCharacters = candidate.characters
            guard index + candidateCharacters.count <= characters.count else { continue }
            if characters[index..<(index + candidateCharacters.count)].elementsEqual(candidateCharacters) {
                return candidate.symbol
            }
        }
        return nil
    }

    private func isIdentifierStart(_ character: Character) -> Bool {
        character.isLetter || character == "_"
    }

    private func isIdentifierContinuation(_ character: Character) -> Bool {
        character.isLetter || character.isNumber || character == "_"
    }

    private func isASCIIDigit(_ character: Character) -> Bool {
        character >= "0" && character <= "9"
    }

    private static func normalizedSymbols(_ input: String) -> String {
        input
            .replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "·", with: "*")
            .replacingOccurrences(of: "÷", with: "/")
            .replacingOccurrences(of: "−", with: "-")
    }
}
