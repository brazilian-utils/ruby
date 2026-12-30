# Migration guide

This guide covers the next incompatible version of `br-utils`. It aligns every
function with the shared contract of the Brazilian Utils libraries, so the same
call gives the same answer in Ruby and in JavaScript. Coming from 0.2.0, read the
sections of the modules you use: the tables show the result of the same call
before and after.

No public method was removed or renamed. Two rules explain most changes:

- `format*` only applies the mask, as far as the digits go. It no longer returns
  `nil` for an invalid value: it returns a string, empty when there is nothing to
  format. Validate first when you need a valid value:
  `CPFUtils.format_cpf(cpf) if CPFUtils.valid?(cpf)`.
- `valid?` accepts the printed form of the value, with spaces, dots, hyphens and
  slashes between the groups, and nothing else.

## Documents and postal codes

### CPFUtils, CNPJUtils and PISUtils

`format_*` no longer validates, and `valid?` accepts the mask.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `CPFUtils.format_cpf('12345678901')` | `nil` | `"123.456.789-01"` |
| `CPFUtils.format_cpf('8217')` | `nil` | `"821.7"` |
| `CPFUtils.format_cpf(nil)` | `nil` | `""` |
| `CPFUtils.valid?('821.785.374-64')` | `false` | `true` |
| `CNPJUtils.format_cnpj('98765432100100')` | `nil` | `"98.765.432/1001-00"` |
| `CNPJUtils.valid?('03.560.714/0001-42')` | `false` | `true` |
| `CNPJUtils.valid?('12.ABC.345/01DE-35', version: 2)` | `false` | `true` |
| `PISUtils.format_pis('123456789')` | `nil` | `"123.45678.9"` |
| `PISUtils.is_valid('120.38619.49-4')` | `false` | `true` |

### CEPUtils

An integer is accepted too.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `CEPUtils.format_cep('123456')` | `nil` | `"12345-6"` |
| `CEPUtils.format_cep('')` | `nil` | `""` |
| `CEPUtils.valid?('01310-100')` | `false` | `true` |
| `CEPUtils.valid?(20040020)` | `false` | `true` |

### VoterIdUtils

A voter ID has 12 digits in every state: the 13-digit form of SP and MG is no
longer accepted. Zeros on the left may be missing.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `VoterIdUtils.is_valid_voter_id('6908 4709 28 28')` | `false` | `true` |
| `VoterIdUtils.is_valid_voter_id('1234567890191')` | `true` | `false` |
| `VoterIdUtils.format_voter_id('1234567890191')` | `"1234 5678 9 01 91"` | `"1234 5678 90 19"` |
| `VoterIdUtils.format_voter_id('123')` | `nil` | `"123"` |
| `VoterIdUtils.parse('1234567890191')` | `"1234567890191"` | `"123456789019"` |

### RENAVAMUtils

Integers, separators and the old 9-digit number are accepted.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `RENAVAMUtils.is_valid_renavam(86769597308)` | `false` | `true` |
| `RENAVAMUtils.is_valid_renavam('8676959730-8')` | `false` | `true` |
| `RENAVAMUtils.is_valid_renavam('639884962')` | `false` | `true` |

### IEUtils

`is_valid(value, uf)` applies the rule of the state, check digits included, as the
Hash form does. Before, it only counted the digits. `DIGIT_COUNTS` was removed.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `IEUtils.is_valid('110.042.490.115', 'SP')` | `true` | `false` |
| `IEUtils.is_valid(110042490114, 'SP')` | `true` | `false` |

### CNHUtils

Only separators are ignored, and the value must be a string. Before, any other
character was ignored too.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `CNHUtils.valid?('CNH 98765432109')` | `true` | `false` |
| `CNHUtils.valid?(98765432109)` | `true` | `false` |

### CNSUtils, CAEPFUtils, CEIUtils, CNOUtils, CertidaoUtils and CreditCardUtils

Separators are accepted between the groups, not anywhere. A certidão is always a
string, because its 32 digits do not fit a number in every language. The religious marriage is
`religious-marriage`, and `accept:` is an Array of types: anything else is ignored.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `CNSUtils.is_valid('1-23456789010000')` | `true` | `false` |
| `CAEPFUtils.is_valid('2-93118610001-84')` | `true` | `false` |
| `CEIUtils.is_valid('1-1583002498-5')` | `true` | `false` |
| `CNOUtils.is_valid('1-1084016806-2')` | `true` | `false` |
| `CertidaoUtils.is_valid(10453901552013100012021000012321)` | `true` | `false` |
| `CertidaoUtils.is_valid('1-0453901552013100012021000012321')` | `true` | `false` |
| `CertidaoUtils.get_info('10453901552013300012021000012310')[:type]` | `"religiousMarriage"` | `"religious-marriage"` |
| `CertidaoUtils.is_valid('10453901552013100012021000012321', accept: 'death')` | `false` | `true` |
| `CreditCardUtils.is_valid('4111111111111111-')` | `true` | `false` |
