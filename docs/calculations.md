# Calculations

The calculator is a pure, local expression engine. It never evaluates code or
uses framework expression APIs, and it has no dependency on AppKit or SwiftUI.

## Architecture

```text
chrigl/Calculations/
  Core/
    CalculationEngine.swift       public facade used by the launcher
    CalculationOutcome.swift      .notCalculation / .result / .failure
    CalculationFailure.swift      typed evaluation failures
    MathFeatureSet.swift          validated constants, functions, operators
    MathDefinitions.swift         definition types and shared result aliases
    MathSupport.swift             finite-result and operator-result helpers
    MathToken.swift               token model
    MathLexer.swift               locale-aware tokenizer
    MathExpression.swift          immutable AST
    ExpressionParser.swift        Pratt parser driven by the feature set
    MathEvaluator.swift           AST evaluation via feature definitions
  Formatting/
    CalculationLocale.swift       decimal and argument separators
    CalculationNumberFormatter.swift  localized display + plain clipboard text
  Features/
    StandardOperators.swift
    StandardConstants.swift
    StandardFunctions.swift
    Trigonometry.swift
    DefaultFeatureSet.swift       composition root for the production feature set
```

Dependencies point inward:

- Core definitions depend only on Foundation.
- Feature modules depend only on Core definition types.
- `DefaultFeatureSet.swift` composes the feature modules.
- The launcher depends on `CalculationEngine` and `CalculationOutcome`.
- Feature modules never import AppKit or SwiftUI.

## Adding a feature

### New function or constant in an existing domain

Edit the appropriate file in `Features/` only:

- `StandardFunctions.swift`: roots, logs, rounding, min/max, future general functions
- `Trigonometry.swift`: trig and inverse trig
- `StandardConstants.swift`: constants and aliases

Add a `FunctionDefinition` using the helpers:

```swift
.unary("cbrt") { value in
    MathSupport.finite(cbrt(value))
}
```

or `.binary`, `.variadic`, or a full `FunctionDefinition` for custom arity.
Overloads may share a name as long as their arity ranges do not overlap
(`log(x)` and `log(x, base)` are separate definitions).

The parser, evaluator, formatter, and launcher do not change.

### New constant or alias

Add a `ConstantDefinition` to `StandardConstants.swift`. Names are
case-insensitive; aliases are separate names such as `pi` and `π`.

### New ordinary operator

Add a definition to the appropriate fixity array in `StandardOperators.swift`:

- `PrefixOperatorDefinition`
- `PostfixOperatorDefinition`
- `InfixOperatorDefinition`

Include the symbol, binding power, and associativity. The Pratt parser and
evaluator read precedence and semantics from these definitions. Symbols can be
multi-character (`**` is an alias for `^`).

Context-sensitive built-ins are intentionally core rules: the dual infix-modulo
and postfix-percent role of `%`, percentage-aware `+`/`-`, and implicit
multiplication. They are not an extension point.

### New feature module

For a new domain (for example, statistics):

1. Add one file under `Features/` containing the definitions.
2. Add one line to `Features/DefaultFeatureSet.swift` to include them.

That two-file change is the expected cost of a new module. Adding another
function to that module later is one file again.

### When Core changes are required

The feature registry handles functions, constants, and ordinary operators that
fit the existing expression grammar. New syntax such as variables, conditionals,
units, matrices, or assignments requires changes to the lexer, AST, parser,
and/or evaluator plus tests. Those changes should stay in Core and must not be
worked around in feature modules.

## Clean-code rules

- Calculation types are pure value types marked `nonisolated` and `Sendable`.
- No hidden global mutable state. `CalculationEngine` receives its feature set
  and locale explicitly.
- No duplicate name/symbol indexes; `MathFeatureSet` validates registrations.
- No function-name or operator-symbol `switch` in parser, evaluator, or formatter.
- Errors are typed (`CalculationFailure`). User-facing strings are mapped in
  the launcher view, not in the engine.
- No force unwraps or crashes for user input in Core.
- No AppKit, SwiftUI, networking, persistence, or clipboard code in Core.
- One feature file should read as a small, self-contained list of definitions.

## Semantics that are easy to forget

- **Mode trigger:** a complete, valid expression replaces app results only when
  it contains a math signal. Bare numbers and bare constants (`42`, `1e3`, `pi`)
  remain app search. Unary signs, `%`, parentheses, operators, functions, and a
  trailing `=` count as signals. Incomplete or malformed input falls back to app
  search; a syntactically complete expression with a domain/runtime error shows
  an error row.
- **Precedence:** postfix `!`/`%` > power `^`/`**` (right-associative) > unary
  `+`/`-` > multiplicative (`*`, `/`, infix `%`, implicit multiplication) >
  additive (`+`, `-`). Multiplicative and additive operators are left-associative.
- **Implicit multiplication:** `2(3+4)`, `3pi`, `2sqrt(9)`, `(2)(3)` are allowed
  at the same precedence as `*`/`/`. Two numeric literals side by side are not.
- **Percent:** `7 % 3` is modulo; `50%` is 0.5; `100 + 10%` is 110;
  `100 - 10%` is 90; `200 * 10%` is 20; `50% + 50%` is 1. A `%` token is modulo
  when a primary operand follows, otherwise it is postfix percent. A leading
  `-` after `%` is treated as additive, so `10%-2` is `(10%) - 2`.
- **Trigonometry:** radian based; inverse functions return radians. Multiples
  of π/2 are normalized so `cos(π/2)` is exactly 0, and `tan(π/2 + πk)`
  is a domain error. Use conversions (for example `acos(0) in deg`; see
  [`conversions.md`](conversions.md)) to switch to degrees.
- **Locale:** input uses the current locale's decimal separator and a matching
  argument separator (`,` normally, `;` where the decimal mark is `,`). Grouping
  separators are not accepted in input. Display is localized; clipboard text is
  plain dot-decimal without grouping.
- **Formatting:** 12 significant digits, trailing zeros removed, negative zero
  normalized to `0`, scientific notation for extreme magnitudes.
- **Limits:** input length is capped at 512 characters and parser nesting is
  capped at 64 levels.

## Verification

Run focused tests while developing a feature, then the full suite:

```sh
xcodebuild test -scheme chrigl -destination 'platform=macOS' -only-testing:chriglTests/MathEngineTests
xcodebuild test -scheme chrigl -destination 'platform=macOS' -only-testing:chriglTests/MathFeatureSetTests
xcodebuild test -scheme chrigl -destination 'platform=macOS'
```

`MathFeatureSetTests` proves that a function, constant, or operator added
through the feature set works end to end without Core changes. New features
should include parser/evaluator coverage and formatting coverage if they affect
output.
