require 'spec_helper'

RSpec.describe BrazilianUtils::MunicipalityUtils do
  describe '.get_by_code' do
    it 'finds São Paulo' do
      expect(described_class.get_by_code('3550308')).to eq(code: '3550308', name: 'São Paulo', stateCode: 'SP')
    end

    it 'accepts a numeric code' do
      expect(described_class.get_by_code(3_550_308)).to eq(described_class.get_by_code('3550308'))
    end

    it 'finds a less common municipality' do
      expect(described_class.get_by_code('5101837')).to eq(
        code: '5101837', name: 'Boa Esperança do Norte', stateCode: 'MT'
      )
    end

    it 'has the name the IBGE gives the municipality today' do
      expect(described_class.get_by_code('2104552')[:name]).to eq('Ribeirãozinho do Maranhão')
      expect(described_class.get_code_by_name(municipalityName: 'Ribeirãozinho do Maranhão', stateCode: 'MA')).to eq('2104552')
    end

    it 'accepts a masked code' do
      expect(described_class.get_by_code('355-030-8')).to eq(described_class.get_by_code('3550308'))
    end

    it 'returns nil for a code not in the table' do
      expect(described_class.get_by_code('0000000')).to be_nil
    end

    it 'returns nil for a too-short code' do
      expect(described_class.get_by_code('123')).to be_nil
    end

    it 'returns nil for a too-long code' do
      expect(described_class.get_by_code('12345678')).to be_nil
    end

    it 'returns nil for an empty string' do
      expect(described_class.get_by_code('')).to be_nil
    end
  end

  describe '.list' do
    it 'returns the single Distrito Federal municipality' do
      expect(described_class.list('DF')).to eq([{ code: '5300108', name: 'Brasília', stateCode: 'DF' }])
    end

    it 'returns an empty array for an unknown state' do
      expect(described_class.list('ZZ')).to eq([])
    end

    it 'ignores case and spaces around the state code' do
      expect(described_class.list(' df ')).to eq(described_class.list('DF'))
    end

    it 'sorts the municipalities with the same name by the state' do
      codes = described_class.list.select { |row| row[:name] == 'Alto Alegre' }.map { |row| row[:stateCode] }
      expect(codes).to eq(%w[RS RR SP])
    end

    it 'returns every municipality when no state is given' do
      expect(described_class.list.size).to eq(5571)
    end
  end

  describe '.get_code_by_name' do
    it 'ignores case and accents' do
      expect(described_class.get_code_by_name(municipalityName: 'sao paulo', stateCode: 'SP')).to eq('3550308')
    end

    it 'takes any character written as an apostrophe' do
      ["'", '’', '‘', '´', '`'].each do |apostrophe|
        name = "Santa Bárbara d#{apostrophe}Oeste"
        expect(described_class.get_code_by_name(municipalityName: name, stateCode: 'SP')).to eq('3545803')
      end
    end

    it 'returns nil when the state has no such municipality' do
      expect(described_class.get_code_by_name(municipalityName: 'São Paulo', stateCode: 'AC')).to be_nil
      expect(described_class.get_code_by_name(nil)).to be_nil
    end
  end

  describe '.list_by_area_code' do
    it 'lists the municipalities of a DDD' do
      expect(described_class.list_by_area_code(61)).to include(code: '5300108', name: 'Brasília', stateCode: 'DF')
      expect(described_class.list_by_area_code(10)).to eq([])
    end
  end

  describe 'an area code of two states' do
    it 'lists the municipalities of both, as copies' do
      rows = described_class.list_by_area_code('61')
      expect(rows.map { |row| row[:stateCode] }.uniq).to contain_exactly('DF', 'GO')
      rows.first[:name] = 'x'
      expect(described_class.list_by_area_code(61).first[:name]).not_to eq('x')
      expect(described_class.list_by_area_code(nil)).to eq([])
    end

    it 'has every municipality in exactly one area code' do
      codes = (11..99).flat_map { |ddd| described_class.list_by_area_code(ddd).map { |row| row[:code] } }
      expect(codes.uniq.length).to eq(codes.length)
      expect(codes.length).to eq(described_class.list.length)
    end
  end
end
