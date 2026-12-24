# frozen_string_literal: true

require 'json'
require 'net/http'
require 'openssl'
require 'uri'
require 'zlib'

# What the generators of scripts/data share. Nothing here goes into the gem, and
# only the standard library is used.
module Datasets
  DATA_DIR = File.expand_path('../lib/brazilian-utils/data', __dir__)
  RETRYABLE_STATUSES = %w[429 500 502 503 504].freeze
  RETRYABLE_ERRORS = [
    SocketError, IOError, SystemCallError, Net::OpenTimeout, Net::ReadTimeout, OpenSSL::SSL::SSLError
  ].freeze
  ATTEMPTS = 3
  REDIRECTS = 5

  ENTITIES = {
    'amp' => '&', 'lt' => '<', 'gt' => '>', 'quot' => '"', 'apos' => "'", 'nbsp' => ' ',
    'ordm' => 'º', 'ordf' => 'ª', 'deg' => '°', 'sect' => '§', 'ndash' => '–', 'mdash' => '—',
    'lsquo' => '‘', 'rsquo' => '’', 'ldquo' => '“', 'rdquo' => '”', 'middot' => '·',
    'aacute' => 'á', 'agrave' => 'à', 'acirc' => 'â', 'atilde' => 'ã', 'eacute' => 'é', 'ecirc' => 'ê',
    'iacute' => 'í', 'oacute' => 'ó', 'ocirc' => 'ô', 'otilde' => 'õ', 'uacute' => 'ú', 'uuml' => 'ü',
    'ccedil' => 'ç', 'Aacute' => 'Á', 'Agrave' => 'À', 'Acirc' => 'Â', 'Atilde' => 'Ã', 'Eacute' => 'É',
    'Ecirc' => 'Ê', 'Iacute' => 'Í', 'Oacute' => 'Ó', 'Ocirc' => 'Ô', 'Otilde' => 'Õ', 'Uacute' => 'Ú',
    'Ccedil' => 'Ç'
  }.freeze

  module_function

  # Bytes of a source: the file named by the environment variable SOURCE, when
  # it is set (for a source downloaded by hand), or the URL.
  def source(url, headers = {}, ca_file: nil)
    ENV['SOURCE'].to_s.empty? ? fetch(url, headers, ca_file: ca_file) : File.binread(ENV['SOURCE'])
  end

  # ca_file is a certificate to trust besides the ones of the system.
  def fetch(url, headers = {}, ca_file: nil)
    (1..ATTEMPTS).each do |attempt|
      begin
        response = follow(URI(url), headers, ca_file && cert_store(ca_file))
        return response.body.b if response.is_a?(Net::HTTPSuccess)

        raise "#{url} answered #{response.code}" if attempt == ATTEMPTS || !RETRYABLE_STATUSES.include?(response.code)
      rescue *RETRYABLE_ERRORS => e
        raise "#{url} is not reachable: #{e.message}" if attempt == ATTEMPTS
      end
      sleep(attempt)
    end
  end

  def cert_store(ca_file)
    OpenSSL::X509::Store.new.tap do |store|
      store.set_default_paths
      store.add_file(ca_file)
    end
  end

  def follow(uri, headers, cert_store = nil)
    REDIRECTS.times do
      options = { use_ssl: uri.scheme == 'https', cert_store: cert_store, open_timeout: 30, read_timeout: 120 }
      response = Net::HTTP.start(uri.host, uri.port, options) do |http|
        http.get(uri.request_uri, headers)
      end
      return response unless response.is_a?(Net::HTTPRedirection)

      uri = URI.join(uri.to_s, response['location'])
    end
    raise "#{uri} redirects too many times"
  end

  # Raises unless a table has at least the entries a complete one holds, so that
  # a broken download never replaces the data.
  def ensure_complete(name, table, minimum)
    raise "#{name} yielded #{table.length} entries, below the #{minimum} of a complete table" if table.length < minimum

    table
  end

  # Writes a data file, only when it changes.
  def write(name, content)
    path = File.join(DATA_DIR, name)
    content = "#{content.chomp}\n"
    raise "Refusing to write an empty #{name}" if JSON.parse(content).empty?

    if File.exist?(path) && File.read(path, encoding: 'UTF-8') == content
      puts "#{name}: no change"
    else
      File.write(path, content, encoding: 'UTF-8')
      puts "#{name}: updated"
    end
  end

  def read(name)
    JSON.parse(File.read(File.join(DATA_DIR, name), encoding: 'UTF-8'))
  end

  # JSON with one entry per line.
  def pretty(data, indent: ' ')
    JSON.pretty_generate(data, indent: indent)
  end

  # JSON of a flat Hash in a single line.
  def single_line(data)
    "{#{data.map { |key, value| "#{JSON.generate(key)}: #{JSON.generate(value)}" }.join(', ')}}"
  end

  # The official table on top of what the gem already has: an entry that exists
  # is never removed nor changed, because the callers may depend on it. The
  # differences are printed, for a person to review.
  def merge(name, current, official)
    gone = current.keys - official.keys
    changed = (current.keys & official.keys).reject { |code| current[code] == official[code] }
    puts "#{name}: #{(official.keys - current.keys).length} new"
    puts "#{name}: kept, although out of the official table: #{gone.join(' ')}" if gone.any?
    puts "#{name}: kept, although the official text changed: #{changed.join(' ')}" if changed.any?
    official.merge(current).sort.to_h
  end

  def squish(text)
    text.gsub(/[[:space:]]+/, ' ').strip
  end

  # Rows of a CSV, with quoted fields that may hold the separator, a line break
  # or a doubled quote.
  def parse_csv(text, separator)
    rows = [[+'']]
    quoted = false
    chars = text.delete_prefix("\uFEFF").gsub(/\r\n?/, "\n").chars
    chars.each_with_index do |char, i|
      if char == '"'
        rows.last.last << char if !quoted && i.positive? && chars[i - 1] == '"'
        quoted = !quoted
      elsif quoted || ![separator, "\n"].include?(char)
        rows.last.last << char
      elsif char == separator
        rows.last << +''
      else
        rows << [+'']
      end
    end
    raise 'The CSV opens a quote it never closes' if quoted

    rows.reject { |row| row == [''] }
  end

  def decode_entities(text)
    text.gsub(/&(?:#(\d+)|#[xX](\h+)|(\w+));/) do |entity|
      if Regexp.last_match(3)
        ENTITIES.fetch(Regexp.last_match(3), entity)
      else
        [Regexp.last_match(1)&.to_i || Regexp.last_match(2).hex].pack('U')
      end
    end
  end

  # Files of a zip archive, by name.
  def unzip(bytes)
    eocd = bytes.b.rindex("PK\x05\x06".b)
    raise 'Not a zip archive' unless eocd

    entries, offset = bytes.byteslice(eocd, 22).unpack('x10vx4V')
    Array.new(entries) do
      header = bytes.byteslice(offset, 46)
      raise 'The zip has a broken central directory' unless header&.start_with?("PK\x01\x02".b)

      method, size, name_length, extra, comment, local = header.unpack('x10vx8Vx4vvvx8V')
      name = bytes.byteslice(offset + 46, name_length).force_encoding('UTF-8')
      offset += 46 + name_length + extra + comment
      local_name, local_extra = bytes.byteslice(local, 30).unpack('x26vv')
      data = bytes.byteslice(local + 30 + local_name + local_extra, size)
      raise "The zip entry #{name} uses the unsupported method #{method}" unless [0, 8].include?(method)

      [name, method.zero? ? data : Zlib::Inflate.new(-Zlib::MAX_WBITS).inflate(data)]
    end.to_h
  end

  # Rows of every sheet of an xlsx workbook, by sheet name; an empty cell is ''.
  def read_xlsx(bytes)
    files = unzip(bytes).transform_values { |content| content.dup.force_encoding('UTF-8') }
    strings = files.fetch('xl/sharedStrings.xml', '').scan(%r{<si\b[^>]*?(?:/>|>(.*?)</si>)}m).map { |body,| join_runs(body.to_s) }
    targets = files.fetch('xl/_rels/workbook.xml.rels').scan(/<Relationship [^>]*>/).to_h do |tag|
      [tag[/\bId="([^"]+)"/, 1], tag[/\bTarget="([^"]+)"/, 1]]
    end
    files.fetch('xl/workbook.xml').scan(/<sheet [^>]*>/).to_h do |tag|
      target = targets.fetch(tag[/\br:id="([^"]+)"/, 1])
      path = target.start_with?('/') ? target.delete_prefix('/') : "xl/#{target}"
      [decode_entities(tag[/\bname="([^"]*)"/, 1]), read_sheet(files.fetch(path), strings)]
    end
  end

  def read_sheet(xml, strings)
    xml.scan(%r{<row\b[^>]*?(?:/>|>(.*?)</row>)}m).map do |body,|
      cells = []
      body.to_s.scan(%r{<c\b([^>]*?)(?:/>|>(.*?)</c>)}m) do |attributes, content|
        column = attributes[/\br="([A-Z]+)\d+"/, 1]
        cells[column_index(column)] = cell_value(attributes[/\bt="([^"]*)"/, 1], content.to_s, strings) if column
      end
      cells.map(&:to_s)
    end
  end

  def column_index(letters)
    letters.each_char.reduce(0) { |index, letter| index * 26 + letter.ord - 64 } - 1
  end

  def cell_value(type, content, strings)
    value = content[%r{<v>([^<]*)</v>}, 1].to_s
    case type
    when 'inlineStr' then join_runs(content)
    when 's' then strings.fetch(Integer(value, 10))
    else decode_entities(value)
    end
  end

  def join_runs(xml)
    decode_entities(xml.gsub(%r{<rPh\b.*?</rPh>}m, '').scan(%r{<t(?:\s[^>]*)?>([^<]*)</t>}).join)
  end

  # Runs a generator from the command line.
  def run(file)
    yield if File.expand_path($PROGRAM_NAME) == File.expand_path(file)
  end
end
