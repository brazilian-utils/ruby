require_relative 'pix-key-utils'
require_relative 'internal'

module BrazilianUtils
  # Utilities for the Pix "BR Code" payload: the EMV-derived TLV (tag-
  # length-value) QR code format defined by the Banco Central's Manual de
  # Padrões para Iniciação do Pix.
  module PixPayloadUtils
    PIX_GUI = 'br.gov.bcb.pix'

    # A location, with no scheme.
    URL_REGEX = %r{
      \A
      [a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)+
      (?:/(?:%[0-9a-f]{2}|[a-z0-9._~!$&'()*+,;=:@-])*)*
      \z
    }ix.freeze
    TXID_REGEX = /\A[A-Za-z0-9]{1,25}\z/.freeze
    ABSENT_TXID = '***'

    MAX_URL_LENGTH = 77
    MAX_NAME_LENGTH = 25
    MAX_CITY_LENGTH = 15
    MAX_AMOUNT_LENGTH = 13
    MAX_DESCRIPTION_LENGTH = 72
    MAX_FIELD_LENGTH = 99
    private_constant :URL_REGEX, :TXID_REGEX, :ABSENT_TXID, :MAX_URL_LENGTH, :MAX_NAME_LENGTH, :MAX_CITY_LENGTH,
                     :MAX_AMOUNT_LENGTH, :MAX_DESCRIPTION_LENGTH, :MAX_FIELD_LENGTH

    # @private
    def self.crc16(str)
      crc = 0xFFFF
      str.each_byte do |byte|
        crc ^= (byte << 8)
        8.times do
          crc = (crc & 0x8000).zero? ? (crc << 1) & 0xFFFF : ((crc << 1) ^ 0x1021) & 0xFFFF
        end
      end
      crc
    end

    private_class_method :crc16

    # Parses a flat TLV string into a Hash of the value of each id.
    #
    # @return [Hash{String => String}, nil] nil when malformed: an empty value,
    #   one that is cut short, or a repeated id.
    #
    # @private
    def self.parse_tlv(str)
      fields = {}
      pos = 0
      while pos < str.length
        header = /\A(\d{2})(\d{2})\z/.match(str[pos, 4])
        return nil unless header

        id = header[1]
        length = header[2].to_i
        value = str[pos + 4, length]
        return nil if length.zero? || value.nil? || value.length != length || fields.key?(id)

        fields[id] = value
        pos += 4 + length
      end
      fields
    end

    private_class_method :parse_tlv

    # @private
    def self.find_pix_merchant_account_info(fields)
      ('26'..'51').each do |id|
        nested = fields.key?(id) && parse_tlv(fields[id])
        return nested if nested && nested['00']&.downcase == PIX_GUI
      end
      nil
    end

    private_class_method :find_pix_merchant_account_info

    # Reads the fields and the merchant account of a valid payload; nil for any
    # other one.
    #
    # @private
    def self.validated_fields(value)
      return nil unless value.is_a?(String)

      payload = Internal.trim(value)
      return nil unless payload.length > 8 && payload[-8, 4] == '6304'
      return nil unless format('%04X', crc16(payload[0...-4])) == payload[-4..-1].upcase
      return nil unless payload.start_with?('000201') && parse_tlv(payload[0...-8])

      fields = parse_tlv(payload)
      return nil unless fields && [nil, '11', '12'].include?(fields['01'])
      return nil unless fields['52']&.match?(/\A\d{4}\z/) && fields['53'] == '986' && fields['58'] == 'BR'
      return nil unless fields['59'] && fields['59'].length <= MAX_NAME_LENGTH
      return nil unless fields['60'] && fields['60'].length <= MAX_CITY_LENGTH

      account = find_pix_merchant_account_info(fields)
      return nil unless account && valid_merchant_account?(account) && valid_amount?(fields['54'], account)

      txid = fields['62'] && parse_tlv(fields['62'])&.fetch('05', nil)
      return nil unless txid && (account.key?('25') || txid == ABSENT_TXID || TXID_REGEX.match?(txid))

      { fields: fields, account: account, txid: txid }
    end

    # Whether a merchant account has either a location (`25`) or a key (`01`) as
    # the DICT writes it, with the withdrawal facilitator (`03`) or not.
    #
    # @private
    def self.valid_merchant_account?(account)
      return !account.key?('01') && !account.key?('03') && URL_REGEX.match?(account['25']) if account.key?('25')
      return false unless account.key?('01') && PixKeyUtils.get_info(account['01'])&.fetch(:value) == account['01']

      account['03'].nil? || account['03'].match?(/\A\d{8}\z/)
    end

    private_class_method :validated_fields

    # A zero amount is fine when the location (`25`) or the withdrawal
    # facilitator (`03`) tells what is to be paid.
    #
    # @private
    def self.valid_amount?(amount, account)
      return true if amount.nil?
      return false unless amount.length <= MAX_AMOUNT_LENGTH && amount.match?(/\A\d+(?:\.\d{0,2})?\z/)

      amount.match?(/[1-9]/) || account.key?('25') || account.key?('03')
    end

    private_class_method :valid_merchant_account?, :valid_amount?

    # Validates a Pix BR Code payload: its structure, its CRC and its fields,
    # the key or the location included.
    #
    # @param value [String]
    # @return [Boolean]
    def self.is_valid(value)
      !validated_fields(value).nil?
    end

    class << self
      alias valid? is_valid
    end

    # Parses a Pix BR Code payload into its fields.
    #
    # @param value [String]
    # @return [Hash, nil] nil for anything {is_valid} rejects. Beside the
    #   merchant and the key or URL, it has the `description` and the
    #   `withdrawalFacilitator` (the ISPB of a Pix Saque) when the payload
    #   carries them.
    def self.get_info(value)
      parsed = validated_fields(value)
      return nil unless parsed

      fields, account, txid = parsed.values_at(:fields, :account, :txid)
      url = account['25']
      info = {
        merchantName: fields['59'],
        merchantCity: fields['60'],
        pointOfInitiation: url || fields['01'] == '12' ? 'dynamic' : 'static'
      }
      { key: '01', url: '25', description: '02', withdrawalFacilitator: '03' }.each do |name, id|
        info[name] = account[id] if account.key?(id)
      end
      return info if url

      info[:amount] = fields['54'].to_f if fields['54']
      info[:txid] = txid unless txid == ABSENT_TXID
      info
    end

    # Writes a field, or nothing when it is empty.
    # @private
    def self.tlv(id, value)
      value.empty? ? '' : "#{id}#{value.length.to_s.rjust(2, '0')}#{value}"
    end

    private_class_method :tlv

    # Generates a Pix BR Code payload.
    #
    # The texts are written in printable ASCII, with no accents, and cut to the
    # size of their field: 25 characters for the name, 15 for the city and up to
    # 72 for the description.
    #
    # @param params [Hash] Exactly one of `:key` (static) or `:url`
    #   (dynamic, with no `https://`) must be given, plus `:merchantName` and
    #   `:merchantCity`, and optionally `:description`. A static one also takes
    #   `:amount` (a number with up to 2 decimal places) and `:txid` (1 to 25
    #   letters and digits).
    # @return [String, nil] nil when the parameters are invalid or
    #   contradictory (e.g. both/neither `:key` and `:url` given).
    def self.generate(params)
      key, url, amount, txid = %i[key url amount txid].map { |name| Internal.option(params, name) }
      return nil if key.nil? == url.nil?
      return nil unless url ? valid_url?(url) && amount.nil? && txid.nil? : valid_txid?(txid)

      name = ascii_field(Internal.option(params, :merchantName), MAX_NAME_LENGTH)
      city = ascii_field(Internal.option(params, :merchantCity), MAX_CITY_LENGTH)
      key = PixKeyUtils.get_info(key)&.fetch(:value) unless url
      return nil if name.empty? || city.empty? || (key.nil? && url.nil?)

      amount_field = amount.nil? ? '' : format_amount(amount)
      return nil unless amount_field

      account = tlv('00', PIX_GUI) + (url ? tlv('25', url) : tlv('01', key))
      room = [MAX_DESCRIPTION_LENGTH, MAX_FIELD_LENGTH - account.length - 4].min
      description = ascii_field(Internal.option(params, :description), [room, 0].max)
      account += tlv('02', description)

      payload = [
        tlv('00', '01'), tlv('01', url ? '12' : ''), tlv('26', account), tlv('52', '0000'), tlv('53', '986'),
        tlv('54', amount_field), tlv('58', 'BR'), tlv('59', name), tlv('60', city),
        tlv('62', tlv('05', txid || ABSENT_TXID)), '6304'
      ].join
      payload + format('%04X', crc16(payload))
    end

    # @private
    def self.valid_url?(url)
      url.is_a?(String) && url.length <= MAX_URL_LENGTH && URL_REGEX.match?(url)
    end

    # @private
    def self.valid_txid?(txid)
      txid.nil? || (txid.is_a?(String) && TXID_REGEX.match?(txid))
    end

    # Writes an amount with 2 decimal places; nil when it has more, is not
    # positive or does not fit the field.
    #
    # @private
    def self.format_amount(amount)
      return nil unless amount.is_a?(Numeric) && amount.real? && amount.to_f.finite?

      text = format('%.2f', amount)
      return nil unless text.length <= MAX_AMOUNT_LENGTH && text.match?(/\A\d+\.\d{2}\z/) && text.match?(/[1-9]/)

      text if format('%.10f', amount).to_f == text.to_f
    end

    # Writes a text in printable ASCII, cut to a size; empty for anything that
    # is not a String.
    #
    # @private
    def self.ascii_field(value, max_length)
      return '' unless value.is_a?(String)

      text = value.unicode_normalize(:nfd).gsub(/[[:space:]]/, ' ').gsub(/[^ -~]/, '').squeeze(' ').strip
      text[0, max_length].strip
    end

    private_class_method :valid_url?, :valid_txid?, :format_amount, :ascii_field
  end
end
