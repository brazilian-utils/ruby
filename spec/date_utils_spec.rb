require 'spec_helper'

RSpec.describe BrazilianUtils::DateUtils do
  describe '.is_holiday' do
    context 'with national holidays' do
      it 'returns true for New Year (Jan 1)' do
        date = Date.new(2024, 1, 1)
        expect(described_class.is_holiday(date)).to be true
      end

      it 'returns true for Tiradentes Day (Apr 21)' do
        date = Date.new(2024, 4, 21)
        expect(described_class.is_holiday(date)).to be true
      end

      it 'returns true for Labor Day (May 1)' do
        date = Date.new(2024, 5, 1)
        expect(described_class.is_holiday(date)).to be true
      end

      it 'returns true for Independence Day (Sep 7)' do
        date = Date.new(2024, 9, 7)
        expect(described_class.is_holiday(date)).to be true
      end

      it 'returns true for Nossa Senhora Aparecida (Oct 12)' do
        date = Date.new(2024, 10, 12)
        expect(described_class.is_holiday(date)).to be true
      end

      it 'returns true for All Souls Day (Nov 2)' do
        date = Date.new(2024, 11, 2)
        expect(described_class.is_holiday(date)).to be true
      end

      it 'returns true for Proclamation of the Republic (Nov 15)' do
        date = Date.new(2024, 11, 15)
        expect(described_class.is_holiday(date)).to be true
      end

      it 'returns true for Christmas (Dec 25)' do
        date = Date.new(2024, 12, 25)
        expect(described_class.is_holiday(date)).to be true
      end

      it 'returns false for a regular day' do
        date = Date.new(2024, 3, 15)
        expect(described_class.is_holiday(date)).to be false
      end

      it 'returns false for a weekend that is not a holiday' do
        date = Date.new(2024, 3, 16) # Saturday
        expect(described_class.is_holiday(date)).to be false
      end
    end

    context 'with state holidays' do
      it 'returns true for São Paulo state holiday (Jul 9)' do
        date = Date.new(2024, 7, 9)
        expect(described_class.is_holiday(date, 'SP')).to be true
      end

      it 'returns false for São Paulo holiday when checking in Rio (Jul 9)' do
        date = Date.new(2024, 7, 9)
        expect(described_class.is_holiday(date, 'RJ')).to be false
      end

      it 'returns true for Rio state holiday (Nov 20 - Consciência Negra)' do
        date = Date.new(2024, 11, 20)
        expect(described_class.is_holiday(date, 'RJ')).to be true
      end

      it 'returns true for Bahia state holiday (Jul 2)' do
        date = Date.new(2024, 7, 2)
        expect(described_class.is_holiday(date, 'BA')).to be true
      end

      it 'returns true for Acre state holiday (Jun 15)' do
        date = Date.new(2024, 6, 15)
        expect(described_class.is_holiday(date, 'AC')).to be true
      end

      it 'returns true for Minas Gerais state holiday (Apr 21)' do
        date = Date.new(2024, 4, 21)
        expect(described_class.is_holiday(date, 'MG')).to be true
      end

      it 'returns false for a regular day in a specific state' do
        date = Date.new(2024, 3, 15)
        expect(described_class.is_holiday(date, 'SP')).to be false
      end

      it 'handles lowercase UF code' do
        date = Date.new(2024, 7, 9)
        expect(described_class.is_holiday(date, 'sp')).to be true
      end
    end

    context 'with invalid inputs' do
      it 'returns false for a non-Date/DateTime/Time argument' do
        expect(described_class.is_holiday('2024-01-01')).to be false
      end

      it 'returns false for nil date' do
        expect(described_class.is_holiday(nil)).to be false
      end

      it 'returns false for an unknown UF, even on a national holiday' do
        date = Date.new(2024, 1, 1)
        expect(described_class.is_holiday(date, 'XX')).to be false
      end

      it 'ignores an unknown UF and returns false on a non-holiday' do
        date = Date.new(2024, 3, 15)
        expect(described_class.is_holiday(date, 'Invalid')).to be false
      end
    end

    context 'with the options Hash form' do
      it 'accepts date: and state: keys' do
        expect(described_class.is_holiday(date: Date.new(2024, 7, 9), state: 'SP')).to be true
      end

      it 'returns false when the options Hash has no date' do
        expect(described_class.is_holiday({})).to be false
      end
    end

    context 'with moveable feasts' do
      it 'recognizes Good Friday 2024 (Mar 29)' do
        expect(described_class.is_holiday(Date.new(2024, 3, 29))).to be true
      end

      it 'recognizes Good Friday 2025 (Apr 18)' do
        expect(described_class.is_holiday(Date.new(2025, 4, 18))).to be true
      end
    end

    context 'with different date types' do
      it 'works with Date objects' do
        date = Date.new(2024, 12, 25)
        expect(described_class.is_holiday(date)).to be true
      end

      it 'works with DateTime objects' do
        date = DateTime.new(2024, 12, 25, 10, 30, 0)
        expect(described_class.is_holiday(date)).to be true
      end

      it 'works with Time objects' do
        date = Time.new(2024, 12, 25, 10, 30, 0)
        expect(described_class.is_holiday(date)).to be true
      end
    end

    context 'across different years' do
      it 'recognizes Christmas in different years' do
        expect(described_class.is_holiday(Date.new(2023, 12, 25))).to be true
        expect(described_class.is_holiday(Date.new(2024, 12, 25))).to be true
        expect(described_class.is_holiday(Date.new(2025, 12, 25))).to be true
      end

      it 'recognizes state holidays in different years' do
        expect(described_class.is_holiday(Date.new(2023, 7, 9), 'SP')).to be true
        expect(described_class.is_holiday(Date.new(2024, 7, 9), 'SP')).to be true
        expect(described_class.is_holiday(Date.new(2025, 7, 9), 'SP')).to be true
      end
    end
  end

  describe '.convert_date_to_text' do
    context 'with valid dates' do
      it 'converts first day of the year' do
        result = described_class.convert_date_to_text('01/01/2024')
        expect(result).to eq('primeiro de janeiro de dois mil e vinte e quatro')
      end

      it 'converts a date with day 1' do
        result = described_class.convert_date_to_text('01/05/2024')
        expect(result).to eq('primeiro de maio de dois mil e vinte e quatro')
      end

      it 'converts a regular date' do
        result = described_class.convert_date_to_text('15/03/2024')
        expect(result).to eq('quinze de março de dois mil e vinte e quatro')
      end

      it 'converts a date with two-digit day' do
        result = described_class.convert_date_to_text('25/12/2023')
        expect(result).to eq('vinte e cinco de dezembro de dois mil e vinte e três')
      end

      it 'converts a date in February' do
        result = described_class.convert_date_to_text('28/02/2024')
        expect(result).to eq('vinte e oito de fevereiro de dois mil e vinte e quatro')
      end

      it 'converts a date in April' do
        result = described_class.convert_date_to_text('21/04/2024')
        expect(result).to eq('vinte e um de abril de dois mil e vinte e quatro')
      end

      it 'converts a date in June' do
        result = described_class.convert_date_to_text('15/06/2024')
        expect(result).to eq('quinze de junho de dois mil e vinte e quatro')
      end

      it 'converts a date in July' do
        result = described_class.convert_date_to_text('09/07/2024')
        expect(result).to eq('nove de julho de dois mil e vinte e quatro')
      end

      it 'converts a date in August' do
        result = described_class.convert_date_to_text('15/08/2024')
        expect(result).to eq('quinze de agosto de dois mil e vinte e quatro')
      end

      it 'converts a date in September' do
        result = described_class.convert_date_to_text('07/09/2024')
        expect(result).to eq('sete de setembro de dois mil e vinte e quatro')
      end

      it 'converts a date in October' do
        result = described_class.convert_date_to_text('12/10/2024')
        expect(result).to eq('doze de outubro de dois mil e vinte e quatro')
      end

      it 'converts a date in November' do
        result = described_class.convert_date_to_text('15/11/2024')
        expect(result).to eq('quinze de novembro de dois mil e vinte e quatro')
      end

      it 'converts last day of the year' do
        result = described_class.convert_date_to_text('31/12/2024')
        expect(result).to eq('trinta e um de dezembro de dois mil e vinte e quatro')
      end

      it 'converts a date with day 10' do
        result = described_class.convert_date_to_text('10/10/2024')
        expect(result).to eq('dez de outubro de dois mil e vinte e quatro')
      end

      it 'converts a date with day 11' do
        result = described_class.convert_date_to_text('11/11/2024')
        expect(result).to eq('onze de novembro de dois mil e vinte e quatro')
      end

      it 'converts a date with day 20' do
        result = described_class.convert_date_to_text('20/01/2024')
        expect(result).to eq('vinte de janeiro de dois mil e vinte e quatro')
      end

      it 'converts a date with day 30' do
        result = described_class.convert_date_to_text('30/04/2024')
        expect(result).to eq('trinta de abril de dois mil e vinte e quatro')
      end
    end

    context 'with an ISO yyyy-mm-dd string' do
      it 'parses and converts an ISO date' do
        result = described_class.convert_date_to_text('2024-12-25')
        expect(result).to eq('vinte e cinco de dezembro de dois mil e vinte e quatro')
      end
    end

    context 'with a Date/Time object' do
      it 'converts a Date' do
        expect(described_class.convert_date_to_text(Date.new(2024, 12, 25)))
          .to eq('vinte e cinco de dezembro de dois mil e vinte e quatro')
      end
    end

    context 'with different years' do
      it 'converts year 2000' do
        result = described_class.convert_date_to_text('01/01/2000')
        expect(result).to eq('primeiro de janeiro de dois mil')
      end

      it 'converts year 2023' do
        result = described_class.convert_date_to_text('15/05/2023')
        expect(result).to eq('quinze de maio de dois mil e vinte e três')
      end

      it 'converts year 2025' do
        result = described_class.convert_date_to_text('20/08/2025')
        expect(result).to eq('vinte de agosto de dois mil e vinte e cinco')
      end

      it 'converts year 1990' do
        result = described_class.convert_date_to_text('10/10/1990')
        expect(result).to eq('dez de outubro de mil novecentos e noventa')
      end
    end

    context 'with leap year dates' do
      it 'converts Feb 29 in a leap year' do
        result = described_class.convert_date_to_text('29/02/2024')
        expect(result).to eq('vinte e nove de fevereiro de dois mil e vinte e quatro')
      end
    end

    context 'with invalid dates' do
      it 'returns an empty string for invalid format (no slashes)' do
        result = described_class.convert_date_to_text('01012024')
        expect(result).to eq('')
      end

      it 'returns an empty string for invalid format (dashes instead of slashes)' do
        result = described_class.convert_date_to_text('01-01-2024')
        expect(result).to eq('')
      end

      it 'returns an empty string for invalid format (yyyy/mm/dd)' do
        result = described_class.convert_date_to_text('2024/01/01')
        expect(result).to eq('')
      end

      it 'returns an empty string for invalid day (32)' do
        result = described_class.convert_date_to_text('32/01/2024')
        expect(result).to eq('')
      end

      it 'returns an empty string for invalid day (00)' do
        result = described_class.convert_date_to_text('00/01/2024')
        expect(result).to eq('')
      end

      it 'returns an empty string for invalid month (13)' do
        result = described_class.convert_date_to_text('01/13/2024')
        expect(result).to eq('')
      end

      it 'returns an empty string for invalid month (00)' do
        result = described_class.convert_date_to_text('01/00/2024')
        expect(result).to eq('')
      end

      it 'returns an empty string for Feb 30' do
        result = described_class.convert_date_to_text('30/02/2024')
        expect(result).to eq('')
      end

      it 'returns an empty string for Feb 29 in non-leap year' do
        result = described_class.convert_date_to_text('29/02/2023')
        expect(result).to eq('')
      end

      it 'returns an empty string for nil input' do
        result = described_class.convert_date_to_text(nil)
        expect(result).to eq('')
      end

      it 'returns an empty string for empty string' do
        result = described_class.convert_date_to_text('')
        expect(result).to eq('')
      end

      it 'returns an empty string for non-string input' do
        result = described_class.convert_date_to_text(123)
        expect(result).to eq('')
      end

      it 'returns an empty string for incomplete date' do
        result = described_class.convert_date_to_text('01/01')
        expect(result).to eq('')
      end

      it 'returns an empty string for date with letters' do
        result = described_class.convert_date_to_text('01/ab/2024')
        expect(result).to eq('')
      end
    end
  end

  describe '.get_holidays' do
    it 'returns an array of holiday hashes for a valid year' do
      holidays = described_class.get_holidays(2024)
      expect(holidays).to be_an(Array)
      expect(holidays).not_to be_empty
      expect(holidays.first).to include(:name, :date, :type)
    end

    it 'sorts holidays by date' do
      holidays = described_class.get_holidays(2024)
      expect(holidays.map { |h| h[:date] }).to eq(holidays.map { |h| h[:date] }.sort)
    end

    it 'includes Dia da Consciência Negra as national from 2024' do
      holidays = described_class.get_holidays(2024)
      consciencia_negra = holidays.find { |h| h[:date] == Date.new(2024, 11, 20) }
      expect(consciencia_negra[:type]).to eq(:national)
    end

    it 'does not include Nov 20 as a national holiday before 2024' do
      holidays = described_class.get_holidays(2023)
      nov20 = holidays.find { |h| h[:date] == Date.new(2023, 11, 20) }
      expect(nov20).to be_nil
    end

    it 'includes Good Friday' do
      holidays = described_class.get_holidays(2024)
      expect(holidays.map { |h| h[:date] }).to include(Date.new(2024, 3, 29))
    end

    it 'includes Carnaval and Corpus Christi as optional' do
      holidays = described_class.get_holidays(2024)
      optional = holidays.select { |h| h[:type] == :optional }
      expect(optional.map { |h| h[:date] }).to include(Date.new(2024, 2, 13), Date.new(2024, 5, 30))
    end

    it 'includes Carnaval Monday (in addition to Carnaval Tuesday) as optional' do
      # Easter Sunday 2024 is March 31st (also implied by the "includes Good
      # Friday" example above, Easter - 2 = March 29th).
      easter = Date.new(2024, 3, 31)
      holidays = described_class.get_holidays(2024)
      optional = holidays.select { |h| h[:type] == :optional && h[:name].start_with?('Carnaval') }

      expect(optional.map { |h| h[:date] }).to contain_exactly(easter - 48, easter - 47)
      expect(easter - 48).to eq(Date.new(2024, 2, 12))
      expect(easter - 47).to eq(Date.new(2024, 2, 13))
    end

    it 'is the same list as the one of the Hash form' do
      [1900, 1980, 2023, 2024, 2025, 2099].each do |year|
        expect(described_class.get_holidays(year)).to eq(described_class.get_holidays(year: year))
      end
    end

    it 'follows the law of the year' do
      names = described_class.get_holidays(2024).map { |h| h[:name] }
      expect(names).to include('Ano novo', 'Páscoa', 'Eleições (primeiro turno)')
      expect(names.length).to eq(15)
      expect(described_class.get_holidays(1950).map { |h| h[:date] }).not_to include(Date.new(1950, 10, 12))
    end

    it 'returns an empty array for an out-of-range year' do
      expect(described_class.get_holidays(1800)).to eq([])
      expect(described_class.get_holidays(2200)).to eq([])
    end

    it 'returns an empty array for a non-integer year' do
      expect(described_class.get_holidays('2024')).to eq([])
    end
  end

  describe '.is_business_day' do
    it 'returns true for a regular weekday' do
      expect(described_class.is_business_day(Date.new(2024, 3, 4))).to be true # Monday
    end

    it 'returns false for a Saturday' do
      expect(described_class.is_business_day(Date.new(2024, 3, 2))).to be false
    end

    it 'returns false for a Sunday' do
      expect(described_class.is_business_day(Date.new(2024, 3, 3))).to be false
    end

    it 'returns false for a national holiday' do
      expect(described_class.is_business_day(Date.new(2024, 1, 1))).to be false
    end

    it 'returns false for Good Friday' do
      expect(described_class.is_business_day(Date.new(2024, 3, 29))).to be false
    end

    it 'counts Carnaval by default' do
      expect(described_class.is_business_day(Date.new(2024, 2, 13))).to be false
    end

    it 'does not count Carnaval when optional: false' do
      expect(described_class.is_business_day(Date.new(2024, 2, 13), optional: false)).to be true
    end

    it 'returns false for a state holiday when that state is given' do
      expect(described_class.is_business_day(Date.new(2024, 7, 9), state: 'SP')).to be false
    end

    it 'returns false for an invalid date' do
      expect(described_class.is_business_day('not a date')).to be false
    end

    it 'has an alias .business_day?' do
      expect(described_class.business_day?(Date.new(2024, 3, 4))).to be true
    end
  end

  describe '.add_business_days' do
    it 'adds business days, skipping the weekend' do
      # Friday 2024-03-01 + 1 business day => Monday 2024-03-04
      result = described_class.add_business_days(Date.new(2024, 3, 1), 1)
      expect(result).to eq(Date.new(2024, 3, 4))
    end

    it 'returns the same date for amount 0' do
      result = described_class.add_business_days(Date.new(2024, 3, 2), 0)
      expect(result).to eq(Date.new(2024, 3, 2))
    end

    it 'walks backwards for a negative amount' do
      result = described_class.add_business_days(Date.new(2024, 3, 4), -1)
      expect(result).to eq(Date.new(2024, 3, 1))
    end

    it 'preserves the time of day for a Time input' do
      time = Time.new(2024, 3, 1, 10, 30, 0)
      result = described_class.add_business_days(time, 1)
      expect(result.hour).to eq(10)
      expect(result.min).to eq(30)
    end

    it 'returns nil for an invalid date' do
      expect(described_class.add_business_days('invalid', 1)).to be_nil
    end

    it 'returns nil for a non-integer amount' do
      expect(described_class.add_business_days(Date.new(2024, 3, 1), 1.5)).to be_nil
    end
  end

  describe '.sub_business_days' do
    it 'subtracts business days' do
      result = described_class.sub_business_days(Date.new(2024, 3, 4), 1)
      expect(result).to eq(Date.new(2024, 3, 1))
    end
  end

  describe '.difference_in_business_days' do
    it 'counts business days between two dates' do
      result = described_class.difference_in_business_days(Date.new(2024, 3, 4), Date.new(2024, 3, 1))
      expect(result).to eq(1)
    end

    it 'returns 0 for the same day' do
      result = described_class.difference_in_business_days(Date.new(2024, 3, 1), Date.new(2024, 3, 1))
      expect(result).to eq(0)
    end

    it 'is negative when laterDate precedes earlierDate' do
      result = described_class.difference_in_business_days(Date.new(2024, 3, 1), Date.new(2024, 3, 4))
      expect(result).to eq(-1)
    end

    it 'returns nil for an invalid date' do
      expect(described_class.difference_in_business_days('invalid', Date.new(2024, 3, 1))).to be_nil
    end
  end

  describe 'BrazilianUtils::Months' do
    describe '.name' do
      it 'returns janeiro for month 1' do
        expect(BrazilianUtils::Months.name(1)).to eq('janeiro')
      end

      it 'returns fevereiro for month 2' do
        expect(BrazilianUtils::Months.name(2)).to eq('fevereiro')
      end

      it 'returns março for month 3' do
        expect(BrazilianUtils::Months.name(3)).to eq('março')
      end

      it 'returns dezembro for month 12' do
        expect(BrazilianUtils::Months.name(12)).to eq('dezembro')
      end

      it 'returns nil for invalid month' do
        expect(BrazilianUtils::Months.name(13)).to be_nil
      end
    end
  end

  describe '.add_business_days at the edges' do
    it 'moves a Time by days, not by seconds' do
      expect(described_class.add_business_days(Time.new(2024, 3, 1, 10, 30, 0), 1)).to eq(Time.new(2024, 3, 4, 10, 30, 0))
      expect(described_class.add_business_days(Time.utc(2024, 3, 4, 10), -1)).to eq(Time.utc(2024, 3, 1, 10))
      expect(described_class.add_business_days(Time.new(2024, 3, 1, 10, 30, 0, '-05:00'), 1))
        .to eq(Time.new(2024, 3, 4, 10, 30, 0, '-05:00'))
    end

    it 'returns nil when it walks out of 1900..2099' do
      expect(described_class.add_business_days(Date.new(2099, 12, 31), 1)).to be_nil
      expect(described_class.sub_business_days(Date.new(1900, 1, 2), 5)).to be_nil
    end

    it 'takes a whole Float' do
      expect(described_class.add_business_days(Date.new(2024, 3, 1), 1.0)).to eq(Date.new(2024, 3, 4))
    end
  end

  describe '.get_holidays with a Hash' do
    def names(params, type)
      described_class.get_holidays(params).select { |holiday| holiday[:type] == type }.map { |holiday| holiday[:name] }
    end

    it 'adds the holidays of the state in force in the year' do
      expect(names({ year: 2024, stateCode: 'SP' }, :state)).to eq(['Revolução Constitucionalista'])
      expect(names({ year: 1996, stateCode: 'SP' }, :state)).to eq([])
      expect(names({ year: 2023, stateCode: 'sp' }, :state)).to include('Dia da Consciência Negra')
      expect(names({ 'year' => 2026, 'stateCode' => 'RJ' }, :state)).to include('Corpus Christi')
    end

    it 'has the elections and moves the holidays the law moves' do
      holidays = described_class.get_holidays(year: 2024, stateCode: 'SC')
      expect(holidays).to include(name: 'Eleições (primeiro turno)', date: Date.new(2024, 10, 6), type: :national)
      expect(holidays).to include(name: 'Dia de Santa Catarina de Alexandria', date: Date.new(2024, 12, 1), type: :state)
    end

    it 'is empty for an unknown state or year' do
      expect(described_class.get_holidays(year: 2024, stateCode: 'XX')).to eq([])
      expect(described_class.get_holidays(year: 1899)).to eq([])
      expect(described_class.get_holidays).to eq([])
    end
  end

  describe '.is_holiday with targetDate and stateCode' do
    it 'checks the holidays of the state' do
      expect(described_class.is_holiday(targetDate: Date.new(2024, 7, 9), stateCode: 'SP')).to be true
      expect(described_class.is_holiday(targetDate: Date.new(2024, 7, 9))).to be false
      expect(described_class.is_holiday(targetDate: Date.new(2024, 1, 1), stateCode: 'XX')).to be false
    end
  end

  describe 'the business day options' do
    it 'stateCode counts the holidays of the state' do
      expect(described_class.is_business_day(Date.new(2024, 7, 9), stateCode: 'SP')).to be false
      expect(described_class.is_business_day(Date.new(2024, 7, 9), stateCode: 'RJ')).to be true
      expect(described_class.is_business_day(Date.new(2024, 7, 9), stateCode: 'XX')).to be false
      expect(described_class.add_business_days(Date.new(2024, 7, 8), 1, stateCode: 'SP')).to eq(Date.new(2024, 7, 10))
      expect(described_class.add_business_days(Date.new(2024, 7, 8), 1, stateCode: 'XX')).to be_nil
      expect(described_class.difference_in_business_days(Date.new(2024, 7, 10), Date.new(2024, 7, 8), stateCode: 'SP')).to eq(1)
    end

    it 'includeSaturday counts the Saturdays that are not holidays' do
      expect(described_class.add_business_days(Date.new(2024, 2, 29), 5)).to eq(Date.new(2024, 3, 7))
      expect(described_class.add_business_days(Date.new(2024, 2, 29), 5, includeSaturday: true)).to eq(Date.new(2024, 3, 6))
      expect(described_class.is_business_day(Date.new(2024, 11, 2), includeSaturday: true)).to be false
    end

    it 'includeOptional: false makes the optional holidays business days' do
      expect(described_class.is_business_day(Date.new(2024, 5, 30), includeOptional: false)).to be true
      expect(described_class.is_business_day(Date.new(2024, 5, 30), includeOptional: false, stateCode: 'DF')).to be false
    end
  end

  describe 'the options of .convert_date_to_text' do
    it 'write only the month out, or put the weekday first' do
      expect(described_class.convert_date_to_text('01/01/2024', style: 'month')).to eq('1º de janeiro de 2024')
      expect(described_class.convert_date_to_text('25/12/2024', weekday: true))
        .to eq('quarta-feira, vinte e cinco de dezembro de dois mil e vinte e quatro')
    end
  end

  describe 'the holidays that move' do
    def date_of(name, year, state)
      described_class.get_holidays(year: year, stateCode: state).find { |holiday| holiday[:name] == name }&.fetch(:date)
    end

    it 'goes from Tuesday to Monday and from Thursday to Friday in Alagoas' do
      expect(date_of('Dia Estadual do Evangélico', 2021, 'AL')).to eq(Date.new(2021, 11, 29))
      expect(date_of('Dia Estadual do Evangélico', 2023, 'AL')).to eq(Date.new(2023, 12, 1))
      expect(date_of('Dia Estadual do Evangélico', 2022, 'AL')).to eq(Date.new(2022, 11, 30))
    end

    it 'is the first Sunday of March in Pernambuco, until 2017' do
      expect(date_of('Revolução Pernambucana', 2017, 'PE')).to eq(Date.new(2017, 3, 5))
      expect(date_of('Revolução Pernambucana', 2018, 'PE')).not_to eq(Date.new(2018, 3, 4))
    end

    it 'is 15 November for the elections of 2020 and absent in odd years' do
      expect(date_of('Eleições (primeiro turno)', 2020, 'SP')).to eq(Date.new(2020, 11, 15))
      expect(date_of('Eleições (primeiro turno)', 2023, 'SP')).to be_nil
    end
  end

  describe 'invalid arguments' do
    it 'are ignored or give nil' do
      date = Date.new(2024, 3, 1)
      expect(described_class.sub_business_days(date, 1.5)).to be_nil
      expect(described_class.add_business_days(Date.new(1800, 1, 1), 1)).to be_nil
      expect(described_class.difference_in_business_days(date, date, stateCode: 'XX')).to be_nil
      expect(described_class.convert_date_to_text('01/01/2024', nil)).to eq(described_class.convert_date_to_text('01/01/2024'))
      expect(described_class.is_holiday(targetDate: 'x', stateCode: 'SP')).to be false
    end
  end

  # The api-contract suite has no cases for the business day functions, since JSON has no
  # dates. These are the ones from the JavaScript library's own tests.
  describe 'the business day cases of the JavaScript library' do
    def day(text)
      Date.iso8601(text)
    end

    {
      ['2024-01-02'] => true, ['2024-01-06'] => false, ['2024-01-07'] => false, ['2024-01-01'] => false,
      ['2024-05-30'] => false, ['2100-01-04'] => false, ['1899-12-29'] => false, ['2099-12-31'] => true,
      ['2024-07-09'] => true, ['2024-07-09', { stateCode: 'SP' }] => false, ['2024-07-10', { stateCode: 'XX' }] => false,
      ['2024-07-10', { stateCode: '' }] => false, ['2024-07-09', { stateCode: ' sp ' }] => false,
      ['2024-07-10', { stateCode: 'sp' }] => true, ['2024-07-09', { stateCode: 5 }] => false,
      ['2025-08-11', { stateCode: 'SC' }] => true, ['2025-08-17', { stateCode: 'SC' }] => false,
      ['2024-02-13', { stateCode: 'RJ', includeOptional: false }] => false,
      ['2024-02-12', { stateCode: 'RJ', includeOptional: false }] => true,
      ['2024-02-13', { stateCode: 'SP', includeOptional: false }] => true,
      ['2008-02-05', { stateCode: 'RJ', includeOptional: false }] => true,
      ['2009-02-24', { stateCode: 'RJ', includeOptional: false }] => false,
      ['2024-05-30', { stateCode: 'DF', includeOptional: false }] => false,
      ['2024-02-13', { includeOptional: false }] => true, ['2024-02-14'] => true,
      ['2024-01-01', { includeOptional: false }] => false, ['2024-01-06', { includeSaturday: true }] => true,
      ['2024-01-07', { includeSaturday: true }] => false, ['2024-11-02', { includeSaturday: true }] => false
    }.each do |(date, options), expected|
      it "is_business_day(#{date}, #{options.inspect}) is #{expected}" do
        expect(described_class.is_business_day(day(date), options || {})).to be expected
      end
    end

    {
      ['2014-09-01', 10] => '2014-09-15', ['2024-01-02', 1] => '2024-01-03', ['2024-01-05', 1] => '2024-01-08',
      ['2100-01-04', 1] => nil, ['2099-12-31', 1] => nil, ['1900-01-02', -1] => nil, ['1900-01-02', 0] => '1900-01-02',
      ['2150-01-01', 0] => nil, ['2024-12-31', 1] => '2025-01-02', ['2024-12-30', 2] => '2025-01-02',
      ['2024-07-08', 1, { stateCode: 'SP' }] => '2024-07-10', ['2024-07-08', 1] => '2024-07-09',
      ['2024-02-09', 1] => '2024-02-14', ['2024-02-09', 1, { includeOptional: false }] => '2024-02-12',
      ['2024-01-05', 1, { includeSaturday: true }] => '2024-01-06', ['2024-11-01', 1, { includeSaturday: true }] => '2024-11-04',
      ['2024-01-08', 6, { includeSaturday: true }] => '2024-01-15', ['2024-01-08', 6] => '2024-01-16',
      ['2024-01-08', -1] => '2024-01-05', ['2024-01-08', -1, { includeSaturday: true }] => '2024-01-06',
      ['2024-01-06', 0] => '2024-01-06', ['2024-01-08', 1.5] => nil, ['2024-01-08', 1, { stateCode: 'XX' }] => nil
    }.each do |(date, amount, options), expected|
      it "add_business_days(#{date}, #{amount}, #{options.inspect}) is #{expected.inspect}, and sub_business_days undoes the sign" do
        expect(described_class.add_business_days(day(date), amount, options || {})).to eq(expected && day(expected))
        expect(described_class.sub_business_days(day(date), -amount, options || {})).to eq(expected && day(expected))
      end
    end

    {
      %w[2014-07-20 2014-01-10] => 130, %w[2024-01-02 2024-01-02] => 0, %w[2024-01-03 2024-01-02] => 1,
      %w[2024-01-02 2024-01-01] => 0, %w[2024-01-08 2024-01-05] => 1, %w[2100-01-05 2100-01-04] => nil,
      %w[2100-01-04 2099-12-31] => nil, %w[1900-01-02 1899-12-29] => nil, %w[2024-01-02 2024-01-03] => -1,
      %w[2024-01-06 2024-01-07] => 0, %w[2025-01-03 2024-12-30] => 3,
      ['2024-07-10', '2024-07-08', { stateCode: 'SP' }] => 1, %w[2024-07-10 2024-07-08] => 2,
      %w[2024-02-14 2024-02-09] => 1, ['2024-02-14', '2024-02-12', { includeOptional: false }] => 2,
      ['2024-01-08', '2024-01-01', { includeSaturday: true }] => 5, ['2024-11-11', '2024-11-01', { includeSaturday: true }] => 7
    }.each do |(later, earlier, options), expected|
      it "difference_in_business_days(#{later}, #{earlier}, #{options.inspect}) is #{expected.inspect}" do
        expect(described_class.difference_in_business_days(day(later), day(earlier), options || {})).to eq(expected)
      end
    end
  end

  describe 'the state by any of its names' do
    it 'gives the same holidays' do
      date = Date.new(2024, 7, 9)
      %i[stateCode state uf].each do |name|
        expect(described_class.is_holiday(targetDate: date, name => 'sp')).to be true
        expect(described_class.is_business_day(date, name => 'SP')).to be false
        expect(described_class.is_business_day(date, name => 'XX')).to be false
        expect(described_class.add_business_days(date, 1, name => 'XX')).to be_nil
      end
      expect(described_class.is_holiday(date: date, state: nil)).to be false
    end
  end

  describe 'a negative difference in business days' do
    it 'counts from the earlier date argument to the later one, not included' do
      expect(described_class.difference_in_business_days(Date.new(2024, 1, 1), Date.new(2024, 1, 8))).to eq(-5)
      expect(described_class.difference_in_business_days(Date.new(2024, 1, 1), Date.new(2024, 1, 8), includeSaturday: true)).to eq(-6)
    end

    it 'ignores the time of a DateTime' do
      later = DateTime.new(2024, 1, 3, 1, 0, 0)
      earlier = DateTime.new(2024, 1, 2, 23, 0, 0)
      expect(described_class.difference_in_business_days(later, earlier)).to eq(1)
    end
  end

  describe 'dates written out' do
    it 'reads the year as a number' do
      expect(described_class.convert_date_to_text('01/01/1800')).to eq('primeiro de janeiro de mil e oitocentos')
      expect(described_class.convert_date_to_text('0000-01-01')).to eq('')
    end

    it 'follows the Gregorian calendar in any year' do
      expect(described_class.convert_date_to_text('1500-02-29')).to eq('')
      expect(described_class.convert_date_to_text('1500-04-22', weekday: true, style: 'month')).to eq('domingo, 22 de abril de 1500')
    end
  end

  describe 'the older options next to the new ones' do
    it 'are not ignored' do
      expect(described_class.is_holiday(date: Date.new(2024, 7, 9), stateCode: 'SP')).to be true
      expect(described_class.is_holiday(date: Date.new(2024, 1, 1), stateCode: 'SP')).to be true
      expect(described_class.is_business_day(Date.new(2024, 7, 9), state: 'SP', includeSaturday: true)).to be false
      expect(described_class.is_business_day(Date.new(2024, 7, 9), 'uf' => 'sp', 'includeOptional' => true)).to be false
      expect(described_class.is_business_day(Date.new(2024, 2, 13), optional: false, includeSaturday: true)).to be true
      expect(described_class.is_business_day(Date.new(2024, 2, 13), optional: false, stateCode: 'SP')).to be true
    end
  end
end
