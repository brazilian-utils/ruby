require 'spec_helper'

RSpec.describe BrazilianUtils::PixPayloadUtils do
  STATIC_EXAMPLE = '00020126580014br.gov.bcb.pix0136123e4567-e12b-12d1-a456-' \
                   '4266554400005204000053039865802BR5913Fulano de Tal6008BRASILIA' \
                   '62070503***63041D3D'.freeze

  WITH_AMOUNT_EXAMPLE = '00020126580014br.gov.bcb.pix0136bee05743-4291-4f3c-9259-59' \
                        '5df1307ba1520400005303986540510.005802BR5914Alexandre Lima' \
                        '6014Pres. Prudente62160512UmIdQualquer63046155'.freeze

  # The city has 19 characters, and the txid hyphens
  OUT_OF_SIZE_EXAMPLE = '00020126580014br.gov.bcb.pix0136bee05743-4291-4f3c-9259-' \
                        '595df1307ba1520400005303986540510.005802BR5914Alexandre Lima' \
                        '6019Presidente Prudente62180514Um-Id-Qualquer6304D475'.freeze

  WRONG_CRC_EXAMPLE = '00020126580014br.gov.bcb.pix0136123e4567-e12b-12d1-a456-' \
                       '4266554400005204000053039865802BR5913Fulano de Tal6008BRASILIA' \
                       '62070503***63041D3E'.freeze

  describe '.is_valid' do
    it 'validates the Bacen static example' do
      expect(described_class.is_valid(STATIC_EXAMPLE)).to be true
    end

    it 'validates a payload with an amount and a txid' do
      expect(described_class.is_valid(WITH_AMOUNT_EXAMPLE)).to be true
    end

    it 'rejects a city or a txid out of the format' do
      expect(described_class.is_valid(OUT_OF_SIZE_EXAMPLE)).to be false
    end

    it 'rejects a payload with a wrong CRC' do
      expect(described_class.is_valid(WRONG_CRC_EXAMPLE)).to be false
    end

    it 'rejects an empty string' do
      expect(described_class.is_valid('')).to be false
    end
  end

  describe '.get_info' do
    it 'parses the Bacen static example' do
      expect(described_class.get_info(STATIC_EXAMPLE)).to eq(
        key: '123e4567-e12b-12d1-a456-426655440000',
        merchantName: 'Fulano de Tal',
        merchantCity: 'BRASILIA',
        pointOfInitiation: 'static'
      )
    end

    it 'parses a payload with an amount and a txid' do
      expect(described_class.get_info(WITH_AMOUNT_EXAMPLE)).to eq(
        key: 'bee05743-4291-4f3c-9259-595df1307ba1',
        merchantName: 'Alexandre Lima',
        merchantCity: 'Pres. Prudente',
        amount: 10.0,
        txid: 'UmIdQualquer',
        pointOfInitiation: 'static'
      )
    end

    it 'returns nil for a wrong CRC' do
      expect(described_class.get_info(WRONG_CRC_EXAMPLE)).to be_nil
    end

    it 'returns nil for an empty string' do
      expect(described_class.get_info('')).to be_nil
    end
  end

  describe '.generate' do
    it 'generates a valid static payload from a key' do
      payload = described_class.generate(
        key: '123.456.789-09', merchantName: 'Fulano de Tal', merchantCity: 'Brasília',
        amount: 10.5, txid: 'abc123'
      )
      expect(described_class.is_valid(payload)).to be true
      expect(described_class.get_info(payload)).to eq(
        merchantName: 'Fulano de Tal', merchantCity: 'Brasilia',
        pointOfInitiation: 'static', key: '12345678909', amount: 10.5, txid: 'abc123'
      )
    end

    it 'generates a valid dynamic payload from a URL' do
      payload = described_class.generate(
        url: 'pix.example.com/qr/v2/abc123', merchantName: 'Loja Teste', merchantCity: 'Sao Paulo'
      )
      expect(described_class.is_valid(payload)).to be true
      expect(described_class.get_info(payload)).to eq(
        merchantName: 'Loja Teste', merchantCity: 'Sao Paulo',
        pointOfInitiation: 'dynamic', url: 'pix.example.com/qr/v2/abc123'
      )
    end

    it 'defaults the txid to the *** marker (no txid) when omitted' do
      payload = described_class.generate(key: '123.456.789-09', merchantName: 'Fulano', merchantCity: 'Brasilia')
      expect(described_class.is_valid(payload)).to be true
      expect(described_class.get_info(payload)[:txid]).to be_nil
    end

    it 'returns nil when neither key nor url is given' do
      expect(described_class.generate(merchantName: 'x', merchantCity: 'y')).to be_nil
    end

    it 'returns nil when both key and url are given' do
      expect(described_class.generate(key: '123.456.789-09', url: 'x', merchantName: 'a', merchantCity: 'b')).to be_nil
    end

    it 'returns nil for an invalid key' do
      expect(described_class.generate(key: 'not-a-key', merchantName: 'a', merchantCity: 'b')).to be_nil
    end
  end

  describe 'the optional fields of the merchant account' do
    it 'has the description' do
      payload = '00020126560014br.gov.bcb.pix0111123456789090219Pagamento do pedido5204000053039865802BR' \
                '5913Fulano de Tal6008BRASILIA62070503***63041B76'
      expect(described_class.get_info(payload)).to include(description: 'Pagamento do pedido')
    end

    it 'has the withdrawal facilitator, with a zero amount' do
      payload = '00020126700014br.gov.bcb.pix0136123e4567-e12b-12d1-a456-4266554400000308123456785204000053039865' \
                '40550.005802BR5913Fulano de Tal6008BRASILIA62070503***630419A4'
      expect(described_class.get_info(payload)).to include(withdrawalFacilitator: '12345678', amount: 50.0)
      payload = '00020126700014br.gov.bcb.pix0136123e4567-e12b-12d1-a456-4266554400000308123456785204000053039865' \
                '4040.005802BR5913Fulano de Tal6008BRASILIA62070503***63043A07'
      expect(described_class.is_valid(payload)).to be true
    end
  end

  describe 'the amount' do
    def with_amount(amount)
      described_class.generate(key: '123.456.789-09', merchantName: 'Fulano', merchantCity: 'Brasilia', amount: amount)
    end

    # A payload with the amount as another application may write it
    def written(amount)
      field = "54#{amount.length.to_s.rjust(2, '0')}#{amount}"
      payload = with_amount(1).sub('54041.00', field)[0...-4]
      payload + format('%04X', described_class.send(:crc16, payload))
    end

    it 'has up to 2 decimal places' do
      expect(described_class.get_info(with_amount(0.1 + 0.2))[:amount]).to eq(0.3)
      expect(described_class.get_info(with_amount(BigDecimal('10.5')))[:amount]).to eq(10.5)
      [1.005, 0, -1, 0.001, 99_999_999_999, Float::NAN, '10'].each { |amount| expect(with_amount(amount)).to be_nil }
    end

    it 'is read with or without the decimal places' do
      { '10' => 10.0, '1.' => 1.0, '1.5' => 1.5 }.each do |text, amount|
        expect(described_class.get_info(written(text))[:amount]).to eq(amount)
      end
      %w[0 0.00 1.234 1,00 -1 abc].each { |text| expect(described_class.is_valid(written(text))).to be false }
    end
  end

  describe 'the fields .generate writes' do
    let(:params) { { key: '+55 11 98765-4321', merchantName: 'José  da Conceição Albuquerque Neto', merchantCity: 'São Paulo' } }

    it 'are cut to their size, in ASCII' do
      info = described_class.get_info(described_class.generate(params))
      expect(info).to include(key: '+5511987654321', merchantName: 'Jose da Conceicao Albuque', merchantCity: 'Sao Paulo')
    end

    it 'have the description in the merchant account' do
      payload = described_class.generate(params.merge(description: 'Pedido nº 1'))
      expect(described_class.get_info(payload)[:description]).to eq('Pedido n 1')
      payload = described_class.generate(params.merge(description: 'x' * 200))
      expect(described_class.get_info(payload)[:description].length).to eq(59)
    end

    it 'have a location with no scheme' do
      url = { url: 'https://pix.example.com/abc', merchantName: 'Loja', merchantCity: 'Recife' }
      expect(described_class.generate(url)).to be_nil
      expect(described_class.generate(url.merge(url: 'pix.example.com/abc', amount: 1))).to be_nil
      expect(described_class.generate(url.merge(url: 'pix.example.com/abc'))).to include('010212')
    end

    it 'have a txid of letters and digits' do
      expect(described_class.generate(params.merge(txid: 'a-b'))).to be_nil
      expect(described_class.generate(params.merge(txid: ''))).to be_nil
      expect(described_class.generate(params.merge(txid: 'x' * 26))).to be_nil
    end
  end
end
