# Migration guide

This guide covers the next incompatible version of `br-utils`. It aligns every
function with the shared contract of the Brazilian Utils libraries, so the same
call gives the same answer in Ruby and in JavaScript. Coming from 0.2.0, read the
sections of the modules you use: the tables show the result of the same call
before and after.

The only public method removed is the helper `BoletoUtils.apply_mask`, and none was
renamed. Two rules explain most changes:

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

## Codes, tables, legal processes, license plates and DF-e keys

### NCMUtils, CNAEUtils, CFOPUtils, CBOUtils and LegalNatureUtils

A number is read as a code only when it is a non-negative integer. A legal
nature has separators only before its last digit.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `NCMUtils.format(8471.3)` | `"8471.3"` | `""` |
| `NCMUtils.parse(-84713012)` | `"84713012"` | `""` |
| `CNAEUtils.format(-6201501)` | `"6201-5/01"` | `""` |
| `CFOPUtils.parse(-5102)` | `"5102"` | `""` |
| `LegalNatureUtils.is_valid('20.62')` | `true` | `false` |

### The CFOP descriptions

Four descriptions become the ones the CONFAZ publishes, as in the JavaScript
library: 5605 ("de outro estabelecimento", it was "para outro"), 5659 and 6659
("de terceiro", it was "de terceiros") and 6112 ("de Terceiros", with the capital
letter of the source).

### The CBO and legal nature tables

The CBO table is exactly the one of the Ministério do Trabalho: 22 occupations it
withdrew are gone, and the titles are the ones it publishes. The retired legal
natures follow the correspondence tables of the CONCLA, and `list` with the
retired codes comes in the order of the codes.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `CBOUtils.is_valid('322105')` | `true` | `false` |
| `CBOUtils.get('114205')` | `{:code=>"114205", :description=>"Dirigentes de entidades de trabalhadores"}` | `{:code=>"114205", :description=>"Dirigente de entidade de trabalhadores"}` |
| `LegalNatureUtils.get('3042')[:currentCode]` | `"3301"` | `"3069"` |
| `LegalNatureUtils.get_description('2100')` | `"Sociedade Mercantil de Capital e Indústria"` | `"Sociedade Mercantil de Capital e Indústria (extinta pelo NCC/2002)"` |

### CSTUtils, BankUtils, MunicipalityUtils and RegistroProfissionalUtils

With `tax: 'icms'`, a CST may come without the digit of the origin. The `tax` is in
lower case: any other value reads every table. The council is
one of `OAB`, `CRM`, `CRO`, `CRP` and `CRC`, in capitals. Municipalities with the
same name are sorted by state. The municipality 2104552 has the name the IBGE gives
it today; `get_code_by_name` no longer finds it by the old one.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `CSTUtils.is_valid('00', tax: 'icms')` | `false` | `true` |
| `CSTUtils.is_valid('07', tax: 'IPI')` | `false` | `true` |
| `BankUtils.get_by_ispb('60.701.190*')` | `nil` | `{:code=>"341", :ispb=>"60701190", :name=>"ITAÚ UNIBANCO S.A."}` |
| `MunicipalityUtils.get_by_code(-3550308)` | `{:code=>"3550308", :name=>"São Paulo", :stateCode=>"SP"}` | `nil` |
| `MunicipalityUtils.get_by_code('2104552')[:name]` | `"Governador Edison Lobão"` | `"Ribeirãozinho do Maranhão"` |
| `MunicipalityUtils.list('df')` | `[]` | `[{:code=>"5300108", :name=>"Brasília", :stateCode=>"DF"}]` |
| `RegistroProfissionalUtils.is_valid(value: '123456/SP', council: 'oab')` | `true` | `false` |

### LegalProcessUtils

A number is valid when its tribunal is one Resolução CNJ 65/2008 gives to the
segment. The table of units of origin (`foros`) of the gem is gone, along with
`LegalProcessUtils::DATA_FILE`: each tribunal codifies its own units, so numbers
with a unit out of that table are now valid.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `LegalProcessUtils.format_legal_process('12345678')` | `nil` | `"1234567-8"` |
| `LegalProcessUtils.format_legal_process('0002080-25.2012.5.15.0049')` | `nil` | `"0002080-25.2012.5.15.0049"` |
| `LegalProcessUtils.is_valid('0002080/25 2012.5.15.0049')` | `false` | `true` |
| `LegalProcessUtils.is_valid('6847650-61.2023.3.03.0000')` | `true` | `false` |

### LicensePlateUtils

`generate` makes Mercosul plates with a letter from K to Z in the 5th position,
because A to J are the plates converted from the old pattern. An unknown format
gives a Mercosul plate instead of `nil`.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `LicensePlateUtils.format_license_plate('ABC12')` | `nil` | `"ABC-12"` |
| `LicensePlateUtils.format_license_plate('1234ABC')` | `nil` | `""` |
| `LicensePlateUtils.is_valid('ABC 1234')` | `false` | `true` |
| `LicensePlateUtils.is_valid('AB-C1234')` | `true` | `false` |
| `LicensePlateUtils.is_valid("ABC1234\nABC")` | `true` | `false` |
| `LicensePlateUtils.get_format('ABC.1234')` | `nil` | `"LLLNNNN"` |
| `LicensePlateUtils.parse('ABC 1D23')` | `"ABC 1D2"` | `"ABC1D23"` |
| `LicensePlateUtils.generate('invalid').class` | `NilClass` | `String` |

### NfeKeyUtils

The month, the form of issue of each model and the list of codes the SEFAZ refuses
are checked. Separators go between groups of 4, not anywhere.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `NfeKeyUtils.is_valid("35171358716523000119550010000000121000123457")` | `true` | `false` |
| `NfeKeyUtils.is_valid("35170458716523000119570010000000122000123453")` | `true` | `false` |
| `NfeKeyUtils.is_valid("35170458716523000119550010000000121876543215")` | `false` | `true` |
| `NfeKeyUtils.is_valid("3-5170458716523000119550010000000121000123458")` | `true` | `false` |
| `NfeKeyUtils.format("3517045871652300011955001000000012100012345899")` | `"3517 0458 7165 2300 0119 5500 1000 0000 1210 0012 3458 99"` | `"3517 0458 7165 2300 0119 5500 1000 0000 1210 0012 3458"` |

## Phone, email and VIN

### PhoneUtils: validation

The DDD must be one of the 67 in use, a mobile number starts with 7, 8 or 9, and a
landline from 2 to 6 (Resolução Anatel 749/2022). Only digits, spaces, parentheses,
`+`, `.`, `-` and `/` are read, so a text with a phone in it is not a phone. The
3-digit service numbers are the ones Anatel designated.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `PhoneUtils.is_valid('11887654321')` | `false` | `true` |
| `PhoneUtils.is_valid('1166778899')` | `false` | `true` |
| `PhoneUtils.is_valid('23987654321')` | `true` | `false` |
| `PhoneUtils.is_valid('Tel. 11987654321')` | `true` | `false` |
| `PhoneUtils.is_valid_service('101')` | `true` | `false` |

### PhoneUtils: format and parse

An incomplete number is formatted as far as it goes, and an explicit `+55` or
`0055` is always removed. `:ddd` is the same mask as `:nanp`.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `PhoneUtils.format_phone('333333', mask: :ddd)` | `""` | `"(33) 3333"` |
| `PhoneUtils.format_phone('+5511994029275')` | `"55119-9402"` | `"11994-0292"` |
| `PhoneUtils.format_phone('0800123456', mask: :service)` | `"0800123456"` | `"0800 123 456"` |
| `PhoneUtils.format_phone('119940', mask: :e164)` | `""` | `"+55119940"` |
| `PhoneUtils.parse('+55 11 9940')` | `"55119940"` | `"119940"` |

### EmailUtils

The apostrophe is accepted, the percent sign is not, and the limits of RFC 5321 are
checked: 64 characters before the `@` and 254 in all.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `EmailUtils.is_valid("o'brien@example.com")` | `false` | `true` |
| `EmailUtils.is_valid('user%test@example.com')` | `true` | `false` |
| `EmailUtils.is_valid("#{'a' * 65}@example.com")` | `true` | `false` |

### VINUtils

The check digit is verified only with `checkDigit: true`, because the Brazilian
rules do not demand it. Pass the option to keep the 0.2.0 behavior.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `VINUtils.is_valid('9BWZZZ377VT004251')` | `false` | `true` |
| `VINUtils.is_valid('1HGCM82633A004353')` | `false` | `true` |

## Text, currency and dates

### TextUtils.capitalize

The default lists are the ones of the contract: more prepositions, the company
designations with a slash or dots, the abbreviations of documents and the Roman
numerals up to XXXIX, in any case. The UF at the end of an address is written in
upper case. `WORD_OR_SEPARATOR_REGEX` was removed.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `TextUtils.capitalize('padaria do zé ltda me')` | `"Padaria do Zé LTDA Me"` | `"Padaria do Zé LTDA ME"` |
| `TextUtils.capitalize('fulano comércio ltda-me')` | `"Fulano Comércio LTDA-Me"` | `"Fulano Comércio LTDA-ME"` |
| `TextUtils.capitalize('rua xv de novembro')` | `"Rua Xv de Novembro"` | `"Rua XV de Novembro"` |
| `TextUtils.capitalize('santana/rs')` | `"Santana/Rs"` | `"Santana/RS"` |
| `TextUtils.capitalize("santo antônio d'oeste - mt")` | `"Santo Antônio D'Oeste - Mt"` | `"Santo Antônio d'Oeste - MT"` |
| `TextUtils.capitalize('meu cpf e rg')` | `"Meu Cpf e Rg"` | `"Meu CPF e RG"` |

### CurrencyUtils

They always give a string, never `nil`: `''` for what is not a number. When
formatting, a string with no digits and `nil` are 0. The sign comes before the `R$`, and the rounding is
done in decimal, half up. The limit of the amount written out is
999.999.999.999.999 reais. Punctuation after the last digits is not
a decimal separator.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `CurrencyUtils.format_currency('invalid')` | `nil` | `"0,00"` |
| `CurrencyUtils.format_currency(nil)` | `nil` | `"0,00"` |
| `CurrencyUtils.format_currency(-1234.56, symbol: true)` | `"R$ -1.234,56"` | `"-R$ 1.234,56"` |
| `CurrencyUtils.format_currency(Float::NAN)` | `nil` | `""` |
| `CurrencyUtils.format_currency(1.005)` | `"1,00"` | `"1,01"` |
| `CurrencyUtils.parse_currency('1234.')` | `12.34` | `1234.0` |
| `CurrencyUtils.format_currency('R$ 1.234,56.')` | `"123.456,00"` | `"1.234,56"` |
| `CurrencyUtils.convert_real_to_text(nil)` | `nil` | `""` |
| `CurrencyUtils.convert_real_to_text(1_000_000_000_000_000)` | `"um quadrilhão de reais"` | `""` |

### DateUtils: holidays and business days

There is one table of holidays, with the years each one was in force. It is also the
one of `get_holidays(2024)`, `is_holiday(date, uf)` and of the options `:state` and
`:uf`. `is_holiday` counts the optional and moveable holidays, and an unknown state
gives `false`. The constants `NATIONAL_HOLIDAYS`, `STATE_HOLIDAYS` and
`NATIONAL_CONSCIENCIA_NEGRA_*` were removed: use `get_holidays`. A negative
`difference_in_business_days` counts the date it starts from.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `DateUtils.get_holidays(2024).length` | `13` | `15` |
| `DateUtils.get_holidays(2024).first[:name]` | `"Ano Novo"` | `"Ano novo"` |
| `DateUtils.is_holiday(Date.new(2024, 2, 13))` | `false` | `true` |
| `DateUtils.is_holiday(Date.new(2024, 1, 1), 'XX')` | `true` | `false` |
| `DateUtils.is_holiday(Date.new(1950, 10, 12))` | `true` | `false` |
| `DateUtils.difference_in_business_days(Date.new(2024, 1, 1), Date.new(2024, 1, 8))` | `-4` | `-5` |

### DateUtils: dates written out

The year is written as any other number.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `DateUtils.convert_date_to_text('01/01/1800')` | `"primeiro de janeiro de mil oitocentos"` | `"primeiro de janeiro de mil e oitocentos"` |
| `DateUtils.convert_date_to_text('29/02/1500')` | `"vinte e nove de fevereiro de mil quinhentos"` | `""` |

## Banks, boleto and Pix

### BankAccountUtils

A bank with a check digit rule of its own is only checked by it, with the sizes of
its agency and account: the generic modulus 10 or 11 is for the other ones. `X` is
only a digit of Banco do Brasil and `P` of Bradesco.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `BankAccountUtils.is_valid(bankCode: '001', agency: '1234', account: '123456', digit: 'X')` | `true` | `false` |
| `BankAccountUtils.is_valid(bankCode: '341', agency: '1234', account: '123456', digit: '0')` | `true` | `false` |
| `BankAccountUtils.is_valid(bankCode: '001', agency: '1584', account: '0021016-9', digit: '6')` | `false` | `true` |

### BoletoUtils

The currency must be the real (9), except in a boleto of a bank known only by its
ISPB, and the line cannot have letters. An incomplete line is formatted as far as
it goes, and `pad:` always completes the 47 digits of a boleto de cobrança. The helper
`apply_mask` was removed: use `format`. The due date of `get_info` is only in
`expirationDate`: the key `dueDate` is gone.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `BoletoUtils.is_valid('60757135008571297205909229083648919190488862573')` | `true` | `false` |
| `BoletoUtils.is_valid('Boleto 00190000090114971860168524522114675860000102656')` | `true` | `false` |
| `BoletoUtils.get_info('00190000090114971860168524522114675860000102656')` | `{:bankCode=>"001", :amount=>102656, :dueDate=>…}` | `{:bankCode=>"001", :amount=>102656, :expirationDate=>…}` |
| `BoletoUtils.format('846', pad: true)` | `"00000.00000 00000.000000 00000.000000 0 00000000000084"` | `"00000.00000 00000.000000 00000.000000 0 00000000000846"` |

### IBANUtils.parse

A negative Integer, or one above 9.007.199.254.740.991, is not read.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `IBANUtils.parse(-1)` | `"1"` | `""` |

### PixKeyUtils

A key is only the key: a text with a document or a phone in it is not one. The
email follows the DICT, which does not ask for a TLD.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `PixKeyUtils.get_info('fulano@example')` | `nil` | `{:type=>"email", :value=>"fulano@example"}` |
| `PixKeyUtils.get_info('ação@example.com')` | `{:type=>"email", :value=>"ação@example.com"}` | `nil` |
| `PixKeyUtils.get_info('CPF 123.456.789-09')` | `{:type=>"cpf", :value=>"12345678909"}` | `nil` |

### PixPayloadUtils.is_valid and get_info

The payload is checked in full: the key or the location, the sizes of the name (25)
and of the city (15), the currency, the amount and the txid, which is mandatory
(`***` when there is none).

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `PixPayloadUtils.is_valid('00020126580014br.gov.bcb.pix0136bee05743-4291-4f3c-9259-595df1307ba1520400005303986540510.005802BR5914Alexandre Lima6019Presidente Prudente62180514Um-Id-Qualquer6304D475')` | `true` | `false` |

### PixPayloadUtils.generate

The description goes in the merchant account, where `get_info` reads it, and a
static payload has no point of initiation. The location is given with no
`https://`. The texts are written in printable ASCII and cut to their size.

| Call | 0.2.0 | Now |
| --- | --- | --- |
| `PixPayloadUtils.generate(key: '123.456.789-09', merchantName: 'Ana', merchantCity: 'Rio', description: 'Oi')` | `"00020101021126330014br.gov.bcb.pix0111123456789095204000053039865802BR5903Ana6003Rio62130503***0202Oi6304D3B4"` | `"00020126390014br.gov.bcb.pix0111123456789090202Oi5204000053039865802BR5903Ana6003Rio62070503***6304CB3A"` |
| `PixPayloadUtils.generate(url: 'https://a.com/b', merchantName: 'Ana', merchantCity: 'Rio')` | `"00020101021226290014br.gov.bcb.pix2507a.com/b5204000053039865802BR5903Ana6003Rio6304DFDA"` | `nil` |
