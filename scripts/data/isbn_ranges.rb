# frozen_string_literal: true

require_relative '../datasets'

module Datasets
  # Hyphenation ranges of the ISBN, from the RangeMessage of the International
  # ISBN Agency.
  # @see https://www.isbn-international.org/range_file_generation
  module ISBNRanges
    URL = 'https://www.isbn-international.org/export_rangemessage.xml'
    LAST = 9_999_999
    MINIMUM_GROUPS = 200

    module_function

    # Each range is [last value, length]; length 0 is a range not in use.
    # @return [Hash] { 'prefixes' => { prefix => ranges }, 'groups' => { group => { 'agency', 'ranges' } } }
    def parse(xml)
      prefixes = entries(xml, 'EAN.UCC').to_h { |prefix, _, ranges| [prefix, ranges] }
      groups = entries(xml, 'Group').to_h { |prefix, agency, ranges| [prefix, { 'agency' => agency, 'ranges' => ranges }] }
      { 'prefixes' => prefixes, 'groups' => groups }
    end

    def entries(xml, tag)
      xml.scan(%r{<#{Regexp.escape(tag)}>(.*?)</#{Regexp.escape(tag)}>}m).map do |body,|
        prefix = read_tag(body, 'Prefix')
        [prefix, read_tag(body, 'Agency'), read_ranges(prefix, body)]
      end
    end

    def read_ranges(prefix, body)
      following = 0
      ranges = body.scan(%r{<Rule>(.*?)</Rule>}m).flat_map do |rule,|
        range = /\A(\d{7})-(\d{7})\z/.match(read_tag(rule, 'Range')) or raise "#{prefix} has an unexpected range"
        first, last = range.captures.map(&:to_i)
        raise "The ranges of #{prefix} overlap" if first < following || last < first

        gap = first > following ? [[first - 1, 0]] : []
        following = last + 1
        gap << [last, read_tag(rule, 'Length').to_i]
      end
      following > LAST ? ranges : ranges << [LAST, 0]
    end

    def read_tag(xml, tag)
      value = xml[%r{<#{tag}>(.*?)</#{tag}>}m, 1] or raise "The RangeMessage has no #{tag}"
      Datasets.decode_entities(value.strip)
    end

    def render(table)
      prefixes = table['prefixes'].map { |prefix, ranges| %(  "#{prefix}": #{inline(ranges)}) }
      groups = table['groups'].map do |group, entry|
        %(  "#{group}": {"agency": #{JSON.generate(entry['agency'])}, "ranges": #{inline(entry['ranges'])}})
      end
      %({\n "prefixes": {\n#{prefixes.join(",\n")}\n },\n "groups": {\n#{groups.join(",\n")}\n }\n}\n)
    end

    def inline(ranges)
      "[#{ranges.map { |range| "[#{range.join(', ')}]" }.join(', ')}]"
    end
  end

  run(__FILE__) do
    table = ISBNRanges.parse(source(ISBNRanges::URL).force_encoding('UTF-8'))
    raise 'The RangeMessage has no prefix' if table['prefixes'].empty?

    ensure_complete('RangeMessage', table['groups'], ISBNRanges::MINIMUM_GROUPS)
    write('isbn_ranges.json', ISBNRanges.render(table))
  end
end
