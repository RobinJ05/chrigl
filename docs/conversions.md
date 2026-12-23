# Conversions

Conversions are a pure, local layer alongside calculations. They never import
AppKit or SwiftUI, and the launcher evaluates them before calculations and
application search.

## Architecture

```text
chrigl/Conversions/
  Core/
    ConversionEngine.swift       facade and quantity syntax
    ConversionOutcome.swift      .notConversion / .result / .failure
    ConversionFailure.swift      typed failures
    ConversionValue.swift        display, copy, optional colour swatch
    ColorSwatch.swift            red/green/blue components in 0...1
    ConversionUnit.swift         unit and domain definitions
    ConversionSet.swift          validated registry and alias index
    ConversionRule.swift         protocol for non-numeric syntax
  Features/
    AngleConversions.swift
    TemperatureConversions.swift
    TimeConversions.swift
    ColorConversions.swift
    DefaultConversionSet.swift   composition root
```

Dependencies point inward exactly like calculations:

- Core depends only on Foundation and calculation Core types.
- Numeric domains supply units (`toBase`/`fromBase`) and a preferred-target
  policy; one generic engine handles parsing, magnitude evaluation, validation,
  and formatting.
- Colour has its own input syntax, so it is a `ConversionRule` instead of a
  numeric domain. Rules and domains are both registered in `ConversionSet`.
- The engine never switches on unit or domain names.

## Adding a conversion

### Unit in an existing domain

Edit that domain file and add a `ConversionUnit` with aliases, a label, and
base conversions. No engine or composition change.

### New numeric domain

1. Add a file under `Features/` defining a `ConversionDomain` with units and
   a target policy (and base validation if needed).
2. Add the domain to `DefaultConversionSet.swift`.

Units must have unique aliases across all domains; `ConversionSet` validates
this at construction.

### New non-numeric syntax

Add a type conforming to `ConversionRule` and register it in
`DefaultConversionSet.swift`.

## Semantics

- Input is a top-level `<calculator expression> <source unit> [in <target unit>]`.
  Magnitudes reuse the calculation lexer, parser, and evaluator, so arithmetic,
  parentheses, unary signs, and locale decimal separators work.
- `in` must be a standalone top-level word. A trailing incomplete `in` does not
  start a conversion.
- Angles: degree and radian default to each other. An unadorned expression with
  a target angle unit assumes radians, so `acos(0) in deg` works.
- Temperature: Celsius and Fahrenheit default to each other; Kelvin defaults to
  Celsius. Any pair works explicitly. Values below absolute zero fail.
- Time: fixed average-Gregorian factors (day = 86,400 s, year = 365.2425 days,
  month = year / 12). Without `in`, the target is the largest unit whose
  absolute value is at least 1, excluding the source unit. Zero keeps the
  source unit.
- Colour: `#RRGGBB`, `#RGB`, and `rgb(r, g, b)` with commas or spaces, no alpha.
  Hex colours must start with `#`; unprefixed six-character hex text is app
  search, not a colour. Hex input shows `rgb(...)`; rgb input shows uppercase
  `#RRGGBB`. The result carries a `ColorSwatch` for the launcher to draw.
- Single-letter unit aliases (`s`, `d`, `h`, `y`, `c`, `f`, `k`) are deliberate
  and can match attached forms such as `2d` or `5c`.
- Display numbers are localised and grouped; clipboard text is plain
  dot-decimal with the unit. Degree and temperature symbols attach to the
  number.
- Recognised conversion input that fails (incompatible units, unknown target,
  below absolute zero, malformed colour) shows a typed failure. Anything that
  is not conversion-shaped falls back to calculations and app search.
