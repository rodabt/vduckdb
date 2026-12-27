# Changelog

## version 0.8.1

- Text getters (`get_array_as_string`, `get_first_row`, `print_table`, `get_data_as_table`, ...) now return real text for column types the DuckDB C reader can't convert, which used to come back as `'NULL'`: TIMESTAMPTZ, TIMETZ, TIMESTAMP_S/MS/NS, TIMESTAMPTZ_NS, ENUM, STRUCT, MAP, UNION, BIT, BIGNUM, GEOMETRY and VARIANT. DuckDB casts them to VARCHAR for a single SELECT; other statements are unchanged. These columns keep their type names in `columns`, and `get_array()` is unchanged
- The first result is kept until the wrapped one succeeds, so a rejected wrapper never costs a third run

## version 0.8.0

Works with DuckDB 1.4.x, 1.5.x and 2.0.1+. No breaking changes: every existing function, field and output stays the same.

- DuckDB 2.x support. `open()` on 2.x creates database files that DuckDB 1.x can still read, so switching the library back is always safe. New `open_with(filename, storage_version: ...)` opts in to other formats, such as `'latest'`
- Fixed: a query whose result has a uuid/list/array column was run twice when it wasn't a single SELECT, so `INSERT ... RETURNING` a uuid inserted twice
- Fixed: uuid/list/array columns are now cast for any single SELECT, also with `SELECT *`, CTEs or no FROM. These used to come back as `'NULL'` (CTEs failed with an error), and on DuckDB 1.x a uuid next to a BLOB or ENUM column crashed the program. Where the old rewrite worked, output is unchanged
- Fixed: each query's result leaked; the previous result is now freed by the next `query()`. The last result stays readable after `close()`, as before
- Fixed: error messages and column names could point to memory DuckDB frees later
- Fixed: the C struct layouts behind `Result` and `Column`, and the `duckdb_open_ext` signature
- New: `is_null()`, `interrupt()`, `progress()`, `library_major()`
- New: native API with several connections per database and prepared statements (positional and named parameters), contributed by Gu Weigang (github.com/guweigang/vduckdb)
- New column types: `geometry`, `variant`, `timestamp_tz_ns` (shown before as `unknown enum value`)
- `update-libs.sh` takes a pinned version (default v1.5.6), understands DuckDB 2.x release files, and no longer empties `src/thirdparty` when a download fails

## version 0.7.1

- libduckdb is also looked up in the executable's own directory
- `print_table` returns an empty string when there are no rows to print

## version 0.7.0

- Added support for arrays without casting explicitly
- Enhanced README.md with comprehensive examples and real-world use cases
- Added module documentation in src/README.md (modules.vlang.io style)
- Fixed API documentation for `get_array_as_string_with_limit()`
- All code examples verified and tested
- Improved error handling examples
- Added troubleshooting section to documentation
- Added production usage references

## version 0.6.10

- Added CSV output
- Improved libduckdb messaging

## version 0.6.9-b

- Added execution time variable db.time_ms (string)
- Breaking changes: 
    - Added function get_data_as_table() that replaces gen_html() that now is marked as deprecated
    - gen_table() no longer generates html either

## version 0.6.9

- Added `mode: html` option to output of `print_table`
- Added new function `get_array_as_string_with_limit(n: int value)`. Default is 100.
- Added explicit `NULL` literal string to NULL outputs when using `get_array_as_string` or `get_array_as_string_with_limit`  

## version 0.6.8

- Added markdown output for print_table

## version 0.6.7

- Fixed strange rare error when using print_table, and a type on README

## version 0.6.6

- Eliminated fatal error compilation when libduckdb library is not present 

## version 0.6.5

- Fixed HugeInt

## version 0.6.4

- Minor code refactoring

## version 0.6.3-pre4: 2024-07-12

- Preparing changes for 0.6.4

## version 0.6.3: 2024-07-11

- More tests
- Changed panics to error for better control
- Changed example

## version 0.6.2: 2024-05-23

- Updated shell updating scripts

## version 0.6.1: 2024-04-29

- Added function to gey duckdb library version
- Padded table output according to data type

## version 0.6.0: 2024-01-19

- Fixed memory issues
- Added date and smallint formats

## 2023-08-31

- Simplified api
- Tested on Linux, Mac, and Windows

## 2023-08-27

- No more termtable dependences

## 20230-07-15

- Huge refactoring
- No need to install libduckdb as a requirement. Shared library is shipped and loaded dynamically with the module
- Simplified wrapper using const functions

## 2023-06-20

- Module renamed to vduckdb

## 2023-06-19

- Added column type identification. Breaking change: dropped `print_table`
- Added specific returning types for most common V types, except dates
- Better data example (from [https://www.datablist.com/learn/csv/download-sample-csv-files])
- Added more tests

## 2023-05-12

- First commit to test library integration with working code
