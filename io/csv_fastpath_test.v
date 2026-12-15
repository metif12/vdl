module io

import encoding.csv

const fast_path_corpus = [
	'a,b\n1,2\n',
	'a,b\n1,2',
	'a,b\r\n1,2\r\n',
	'a,b\r\n\r\n1,2\r\n',
	'a,b\n\n1,2\n\n',
	'a,b,\n1,2,\n',
	',\n,\n',
	'a\n1\n2\n',
	'a,b\n1,2,3\n',
	'a,b\n1\n',
	'a,b\n 1 , 2 \n',
	'a,b\n1,2\n#not-a-comment\n',
	'a,"b,c"\n1,2\n',
	'a,b\r1,2\r',
	'a,b\r\n1,2\r3,4\n',
	'\n\n',
	'a,b\n\n',
	'one\n',
	'one',
]

fn assert_scanner_matches_vlib(input string, delimiter u8) {
	mut reader := csv.new_reader(input, delimiter: delimiter, comment: `#`)
	mut scanner := new_fast_csv_scanner(input, delimiter)
	mut rec := []string{}
	for {
		want := reader.read() or { break }
		assert scanner.next_into(mut rec), 'fast scanner ended early on `${input}`'
		assert rec == want, 'input `${input}`: got ${rec}, want ${want}'
	}
	assert !scanner.next_into(mut rec), 'fast scanner produced extra records for `${input}`'
}

fn test_fast_csv_scanner_matches_vlib_reader() {
	for input in fast_path_corpus {
		if can_scan_csv_fast(input, `,`, `#`) {
			assert_scanner_matches_vlib(input, `,`)
		}
	}
	// Other common delimiters over a mixed-endings corpus.
	mixed := [
		['a;b\n1;2\n', ';'],
		['a;b\r\n1;2\r\n', ';'],
		[';\n;\n', ';'],
		['a;b\n\n1;2', ';'],
		['a\tb\n1\t2\n', '\t'],
		['a\tb\r\n1\t2\r\n', '\t'],
		['\t\n\t\n', '\t'],
		['a|b\n1|2\n', '|'],
		['|\n|\n', '|'],
	]
	for pair in mixed {
		input := pair[0]
		delimiter := pair[1][0]
		if can_scan_csv_fast(input, delimiter, `#`) {
			assert_scanner_matches_vlib(input, delimiter)
		}
	}
}

fn test_fast_csv_scanner_matches_vlib_reader_on_random_input() {
	// Deterministic fuzz-lite: random strings over the bytes that matter for
	// the scanner (fields, delimiter, CR/LF, spaces) must produce exactly the
	// vlib reader's records whenever the fast path qualifies.
	alphabet := ['a', 'b', ',', '\n', '\r', ' ']
	mut rng := u64(0x2545f4914f6cdd1d)
	for _ in 0 .. 300 {
		rng ^= rng << 13
		rng ^= rng >> 7
		rng ^= rng << 17
		length := int(rng % 40)
		mut input := ''
		for _ in 0 .. length {
			rng ^= rng << 13
			rng ^= rng >> 7
			rng ^= rng << 17
			input += alphabet[int(rng % u64(alphabet.len))]
		}
		if can_scan_csv_fast(input, `,`, `#`) {
			assert_scanner_matches_vlib(input, `,`)
		}
	}
}

fn test_fast_csv_path_requires_plain_input() {
	assert can_scan_csv_fast('a,b\n1,2\n', `,`, `#`)
	assert can_scan_csv_fast('a;b\r\n1;2\r\n', `;`, `#`)
	assert !can_scan_csv_fast('a,"b"\n', `,`, `#`)
	assert !can_scan_csv_fast('a,b\n#x\n', `,`, `#`)
	assert !can_scan_csv_fast('a,b\r1,2', `,`, `#`)
	assert !can_scan_csv_fast('a,b\n', `\n`, `#`)
	assert !can_scan_csv_fast('a,b\n', `,`, `,`)
}
