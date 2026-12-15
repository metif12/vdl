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

fn test_fast_csv_scanner_matches_vlib_reader() {
	for input in fast_path_corpus {
		if !can_scan_csv_fast(input, `,`, `#`) {
			continue
		}
		mut reader := csv.new_reader(input, delimiter: `,`, comment: `#`)
		mut scanner := new_fast_csv_scanner(input, `,`)
		mut rec := []string{}
		for {
			want := reader.read() or { break }
			assert scanner.next_into(mut rec), 'fast scanner ended early on ${input}'
			assert rec == want, 'input ${input}: got ${rec}, want ${want}'
		}
		assert !scanner.next_into(mut rec), 'fast scanner produced extra records for ${input}'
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
