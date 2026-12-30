require 'spec_helper'
require 'tmpdir'
require_relative '../../scripts/datasets'
require_relative 'zip_builder'

RSpec.describe Datasets do
  describe '.parse_csv' do
    it 'reads quoted fields with separators, line breaks and doubled quotes' do
      expect(described_class.parse_csv("\uFEFFa;b\r\n\"1;\n2\";\"o \"\"x\"\"\"\r\n\r\n;\"\"\n", ';')).to eq(
        [%w[a b], ["1;\n2", 'o "x"'], ['', '']]
      )
    end

    it 'rejects a quote that never closes' do
      expect { described_class.parse_csv("a;\"b\n", ';') }.to raise_error(/never closes/)
    end
  end

  describe '.unzip' do
    it 'returns every file by name' do
      files = { 'a.csv' => 'um', 'pasta/b.csv' => 'dois' * 100 }

      expect(described_class.unzip(ZipBuilder.zip(files))).to eq(files)
    end

    it 'rejects what is not a zip' do
      expect { described_class.unzip('<html>') }.to raise_error('Not a zip archive')
    end
  end

  describe '.read_xlsx' do
    it 'returns the rows of every sheet, with empty cells as ""' do
      sheets = { 'Um & Dois' => [['Código', 'Descrição'], ['01', 'P&D "x"']], 'B' => [[1, nil, 'ç']] }

      expect(described_class.read_xlsx(ZipBuilder.xlsx(sheets))).to eq(
        'Um & Dois' => [['Código', 'Descrição'], ['01', 'P&D "x"']], 'B' => [['1', '', 'ç']]
      )
    end
  end

  describe '.decode_entities' do
    it 'decodes names and numbers once, and keeps the unknown ones' do
      expect(described_class.decode_entities('&ccedil;&#227;&#xE9; &amp;lt; &foo;')).to eq('çãé &lt; &foo;')
    end
  end

  describe '.merge' do
    it 'keeps the existing entries, adds the new ones and prints the differences' do
      expect do
        merged = described_class.merge('x.json', { '1' => 'a', '3' => 'c' }, { '2' => 'b', '3' => 'C' })
        expect(merged.to_a).to eq([%w[1 a], %w[2 b], %w[3 c]])
      end.to output(/1 new.*out of the official table: 1\n.*text changed: 3\n/m).to_stdout
    end
  end

  describe '.ensure_complete' do
    it 'rejects a table below the minimum' do
      expect { described_class.ensure_complete('X', { 'a' => 1 }, 2) }.to raise_error(/yielded 1 entries/)
      expect(described_class.ensure_complete('X', [1, 2], 2)).to eq([1, 2])
    end
  end

  describe '.write' do
    around { |example| Dir.mktmpdir { |dir| @dir = dir and example.run } }
    before { stub_const('Datasets::DATA_DIR', @dir) }

    it 'writes only when the content changes' do
      expect { described_class.write('x.json', '{"a": 1}') }.to output("x.json: updated\n").to_stdout
      expect { described_class.write('x.json', "{\"a\": 1}\n") }.to output("x.json: no change\n").to_stdout
      expect(described_class.read('x.json')).to eq('a' => 1)
    end

    it 'never replaces a file with an empty table' do
      File.write(File.join(@dir, 'x.json'), '{"a": 1}')

      expect { described_class.write('x.json', '{}') }.to raise_error(/empty x.json/)
      expect(described_class.read('x.json')).to eq('a' => 1)
    end
  end

  describe '.source' do
    around do |example|
      previous = ENV['SOURCE']
      example.run
      ENV['SOURCE'] = previous
    end

    it 'reads the file named by SOURCE instead of the URL' do
      ENV['SOURCE'] = __FILE__

      expect(described_class).not_to receive(:fetch)
      expect(described_class.source('https://example.com')).to eq(File.binread(__FILE__))
    end
  end

  describe '.fetch' do
    def response(type, code, body = '', headers = {})
      type.new('1.1', code, '').tap do |answer|
        headers.each { |name, value| answer[name] = value }
        allow(answer).to receive(:body).and_return(body)
      end
    end

    before { allow(described_class).to receive(:sleep) }

    it 'retries the statuses that may pass and follows redirects' do
      http = instance_double(Net::HTTP)
      allow(Net::HTTP).to receive(:start) { |*, &block| block.call(http) }
      allow(http).to receive(:get).and_return(
        response(Net::HTTPServiceUnavailable, '503'),
        response(Net::HTTPFound, '302', '', 'location' => '/b'),
        response(Net::HTTPOK, '200', 'ok')
      )

      expect(described_class.fetch('https://example.com/a')).to eq('ok')
      expect(http).to have_received(:get).with('/b', {})
    end

    it 'trusts the certificate of ca_file besides the ones of the system' do
      file = File.expand_path('../../scripts/data/isrg-root-yr-by-x1.pem', __dir__)
      allow(Net::HTTP).to receive(:start).and_return(response(Net::HTTPOK, '200', 'ok'))

      described_class.fetch('https://example.com', {}, ca_file: file)

      expect(Net::HTTP).to have_received(:start).with('example.com', 443, hash_including(cert_store: OpenSSL::X509::Store))
      expect(described_class.cert_store(file).verify(OpenSSL::X509::Certificate.new(File.read(file)))).to be(true)
    end

    it 'raises on an error status' do
      allow(described_class).to receive(:follow).and_return(response(Net::HTTPNotFound, '404'))

      expect { described_class.fetch('https://example.com') }.to raise_error('https://example.com answered 404')
      expect(described_class).to have_received(:follow).once
    end

    it 'raises when the host stays unreachable' do
      allow(described_class).to receive(:follow).and_raise(SocketError, 'no')

      expect { described_class.fetch('https://example.com') }.to raise_error(/not reachable: no/)
      expect(described_class).to have_received(:follow).exactly(3).times
    end
  end
end
