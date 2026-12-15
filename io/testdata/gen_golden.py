#!/usr/bin/env python3
"""Regenerate the PyArrow golden interop fixtures in this directory.

Requires PyArrow (generated with pyarrow 26.0.1). The table is:

    i: int64    [1, -2, None, 4000000000]
    f: float64  [1.5, -0.25, None, 3.0]
    s: string   ["alpha", None, "gamma", ""]
    b: bool     [True, False, None, True]

Files: golden.parquet (plain, no dict), golden_snappy_dict.parquet
(PyArrow defaults), golden.arrow (IPC file), golden.arrows (IPC stream),
golden_multipage.parquet (4000 rows i=0..3999 / s="v{i%7}" written with
data_page_size=256 so each column chunk spans many data pages),
golden_int32_float32{,_dict}.parquet (INT32/FLOAT columns with nulls and
range extremes; vdl widens them losslessly to i64/f64), and the Data Page
V2 fixtures golden_v2_{snappy,gzip,lz4_raw}.parquet (same 8-row typed
table, V2 pages across codecs), golden_v2_plain_multipage.parquet (400 rows
written with data_page_size=96 so V2 pages repeat within a chunk), and
golden_v2_all_null.parquet (an all-null column whose compressed V2 values
section is empty).

The V tests in ../io_test.v assert vdl reads these byte-exactly. The
reverse direction (vdl writes, PyArrow reads) was verified manually with
the same table via io.write_parquet / write_arrow_file /
write_arrow_stream and `to_pydict()` equality; re-run that check here
after regenerating if writer code changes.
"""
import os

import pyarrow as pa
import pyarrow.ipc as ipc
import pyarrow.parquet as pq

OUT = os.path.dirname(os.path.abspath(__file__))


def main():
    t = pa.table(
        {
            "i": pa.array([1, -2, None, 4000000000], pa.int64()),
            "f": pa.array([1.5, -0.25, None, 3.0], pa.float64()),
            "s": pa.array(["alpha", None, "gamma", ""], pa.string()),
            "b": pa.array([True, False, None, True], pa.bool_()),
        }
    )
    pq.write_table(
        t, os.path.join(OUT, "golden.parquet"), compression=None, use_dictionary=False
    )
    pq.write_table(t, os.path.join(OUT, "golden_snappy_dict.parquet"))
    with pa.OSFile(os.path.join(OUT, "golden.arrow"), "wb") as sink:
        with ipc.new_file(sink, t.schema) as w:
            w.write_table(t)
    with pa.OSFile(os.path.join(OUT, "golden.arrows"), "wb") as sink:
        with ipc.new_stream(sink, t.schema) as w:
            w.write_table(t)
    multi = pa.table(
        {
            "i": pa.array(list(range(4000)), pa.int64()),
            "s": pa.array([f"v{i % 7}" for i in range(4000)], pa.string()),
        }
    )
    pq.write_table(
        multi,
        os.path.join(OUT, "golden_multipage.parquet"),
        data_page_size=256,
        write_statistics=False,
    )
    narrow = pa.table(
        {
            "i32": pa.array([2147483647, -2147483648, None, -1], pa.int32()),
            "f32": pa.array([1.5, -0.25, None, 16777216.0], pa.float32()),
        }
    )
    pq.write_table(
        narrow,
        os.path.join(OUT, "golden_int32_float32.parquet"),
        compression=None,
        use_dictionary=False,
    )
    pq.write_table(
        narrow, os.path.join(OUT, "golden_int32_float32_dict.parquet")
    )
    v2 = pa.table(
        {
            "i": pa.array([1, -2, None, 4000000000, 5, None, 7, 8], pa.int64()),
            "f": pa.array([1.5, -0.25, None, 3.0, 5.5, None, 7.25, 8.0], pa.float64()),
            "s": pa.array(["alpha", None, "gamma", "", "e", None, "g", "h"], pa.string()),
            "b": pa.array([True, False, None, True, False, None, True, False], pa.bool_()),
        }
    )
    for name, compression, use_dictionary in [
        ("golden_v2_snappy.parquet", "snappy", True),
        ("golden_v2_gzip.parquet", "gzip", False),
        ("golden_v2_lz4_raw.parquet", "lz4", False),
    ]:
        pq.write_table(
            v2,
            os.path.join(OUT, name),
            data_page_version="2.0",
            compression=compression,
            use_dictionary=use_dictionary,
            write_statistics=False,
        )
    v2_multi = pa.table(
        {
            "i": pa.array(list(range(400)), pa.int64()),
            "s": pa.array([f"v{i % 5}" for i in range(400)], pa.string()),
        }
    )
    pq.write_table(
        v2_multi,
        os.path.join(OUT, "golden_v2_plain_multipage.parquet"),
        data_page_version="2.0",
        compression=None,
        use_dictionary=False,
        data_page_size=96,
        write_statistics=False,
    )
    all_null = pa.table({"n": pa.array([None] * 8, pa.int64())})
    pq.write_table(
        all_null,
        os.path.join(OUT, "golden_v2_all_null.parquet"),
        data_page_version="2.0",
        compression="zstd",
        write_statistics=False,
    )
    print("regenerated goldens in", OUT)


if __name__ == "__main__":
    main()
