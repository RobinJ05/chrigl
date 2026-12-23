import Foundation

nonisolated enum ConversionSetError: Error, Equatable, Sendable {
    case emptyAlias(String)
    case duplicateAlias(String)
    case emptyDomain(String)
    case emptyUnit
    case unitAliasCollisionInDomain(String)
}

/// Validated registry of numeric conversion domains and special syntax rules.
/// The engine never switches on domain names; composition lives in
/// `DefaultConversionSet.swift`.
nonisolated struct ConversionSet: Sendable {
    nonisolated struct UnitBinding: Sendable {
        let domainIndex: Int
        let unitIndex: Int
    }

    nonisolated struct AliasEntry: Sendable {
        let alias: String
        let binding: UnitBinding
    }

    let domains: [ConversionDomain]
    let rules: [any ConversionRule]

    private let aliasIndex: [String: UnitBinding]
    private let aliasEntries: [AliasEntry]

    init(domains: [ConversionDomain], rules: [any ConversionRule] = []) throws {
        var index: [String: UnitBinding] = [:]
        for (domainIndex, domain) in domains.enumerated() {
            guard !domain.units.isEmpty else {
                throw ConversionSetError.emptyDomain(domain.id)
            }
            var domainAliases = Set<String>()
            for (unitIndex, unit) in domain.units.enumerated() {
                guard !unit.id.isEmpty else { throw ConversionSetError.emptyUnit }
                for rawAlias in unit.aliases {
                    let alias = Self.normalizedAlias(rawAlias)
                    guard !alias.isEmpty else { throw ConversionSetError.emptyAlias(rawAlias) }
                    guard domainAliases.insert(alias).inserted else {
                        throw ConversionSetError.unitAliasCollisionInDomain(alias)
                    }
                    guard index[alias] == nil else {
                        throw ConversionSetError.duplicateAlias(alias)
                    }
                    index[alias] = UnitBinding(domainIndex: domainIndex, unitIndex: unitIndex)
                }
            }
        }

        self.domains = domains
        self.rules = rules
        self.aliasIndex = index
        self.aliasEntries = index
            .map { AliasEntry(alias: $0.key, binding: $0.value) }
            .sorted { lhs, rhs in
                if lhs.alias.count != rhs.alias.count { return lhs.alias.count > rhs.alias.count }
                return lhs.alias < rhs.alias
            }
    }

    func binding(for alias: String) -> UnitBinding? {
        aliasIndex[Self.normalizedAlias(alias)]
    }

    func unit(for binding: UnitBinding) -> ConversionUnit {
        domains[binding.domainIndex].units[binding.unitIndex]
    }

    func domain(for binding: UnitBinding) -> ConversionDomain {
        domains[binding.domainIndex]
    }

    var aliasesLongestFirst: [AliasEntry] {
        aliasEntries
    }

    static func normalizedAlias(_ alias: String) -> String {
        alias.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
