module vduckdb

import os

fn mem_db() DuckDB {
	mut db := DuckDB{}
	db.open(':memory:') or { panic(err) }
	return db
}

fn test_result_struct_matches_c_layout() {
	assert sizeof(Result) == 48
	assert sizeof(Column) == 40
	assert sizeof(QueryProgress) == 24
}

fn test_library_major_matches_version_string() {
	v := duckdb_library_version()
	assert v.starts_with('v')
	assert library_major() == v[1..].all_before('.').int()
	assert library_major() >= 1
}

fn test_insert_returning_uuid_runs_once() {
	mut db := mem_db()
	defer { db.close() }
	db.query('CREATE TABLE t (id UUID)')!
	db.query('INSERT INTO t VALUES (uuid()) RETURNING id')!
	db.query('SELECT count(*) AS n FROM t')!
	assert db.get_first_row()['n'] == '1'
}

fn test_multi_statement_with_uuid_runs_once() {
	mut db := mem_db()
	defer { db.close() }
	db.query('CREATE TABLE t (id UUID)')!
	db.query('INSERT INTO t VALUES (uuid()); SELECT id FROM t')!
	db.query('SELECT count(*) AS n FROM t')!
	assert db.get_first_row()['n'] == '1'
}

fn test_single_select_with_list_still_cast() {
	mut db := mem_db()
	defer { db.close() }
	db.query('CREATE TABLE l AS SELECT [1, 2, 3] AS x, 7 AS y')!
	db.query('SELECT x, y FROM l')!
	assert db.has_arrays
	assert db.get_first_row()['x'] == '[1, 2, 3]'
	assert db.get_first_row()['y'] == '7'
}

fn test_error_message_survives_next_query() {
	mut db := mem_db()
	defer { db.close() }
	mut msg := ''
	db.query('SELECT * FROM no_such_table') or { msg = err.msg() }
	assert msg.contains('no_such_table')
	db.query('SELECT 1 AS a')!
	assert msg.contains('no_such_table')
	assert db.get_first_row()['a'] == '1'
}

fn test_result_pointer_is_reused_across_queries() {
	mut db := mem_db()
	defer { db.close() }
	db.query('SELECT 1 AS a')!
	p := voidptr(db.result)
	for i in 0 .. 2000 {
		db.query('SELECT ${i} AS a, range AS r FROM range(50)')!
	}
	assert voidptr(db.result) == p
	assert db.num_rows == 50
	assert db.get_first_row()['a'] == '1999'
}

fn test_result_still_readable_after_close() {
	mut db := mem_db()
	db.query("SELECT 'x' AS a")!
	db.close()
	assert db.get_first_row()['a'] == 'x'
	db.close()
}

fn test_is_null_tells_null_from_text() {
	mut db := mem_db()
	defer { db.close() }
	db.query("SELECT NULL::VARCHAR AS a, 'NULL' AS b")!
	row := db.get_first_row()
	assert row['a'] == 'NULL'
	assert row['b'] == 'NULL'
	assert db.is_null(0, 0)
	assert !db.is_null(1, 0)
}

fn test_progress_and_interrupt_are_callable() {
	mut db := mem_db()
	defer { db.close() }
	db.query('SELECT 1')!
	p := db.progress()
	assert p.percentage <= 100.0
	db.interrupt()
	db.query('SELECT 2 AS b')!
	assert db.get_first_row()['b'] == '2'
}

fn test_new_type_names() {
	mut db := mem_db()
	defer { db.close() }
	if duckdb_library_version() < 'v1.5' {
		return
	}
	db.query('SELECT 1::VARIANT AS v')!
	assert db.columns['v'] == 'variant'
}

fn storage_tag(mut db DuckDB, name string) string {
	db.query("SELECT tags['storage_version'] AS s FROM duckdb_databases() WHERE database_name = '${name}'") or {
		return ''
	}
	return db.get_first_row()['s'] or { '' }
}

fn test_open_with_storage_version_creates_readable_file() {
	dir := os.join_path(os.temp_dir(), 'vduckdb-storage-${os.getpid()}')
	os.mkdir_all(dir)!
	defer { os.rmdir_all(dir) or {} }
	path := os.join_path(dir, 'a.db')
	mut db := DuckDB{}
	db.open_with(path, storage_version: 'v1.0.0')!
	db.query('CREATE TABLE t AS SELECT 42 AS x')!
	db.query('SELECT x FROM t')!
	assert db.get_first_row()['x'] == '42'
	db.close()
	mut db2 := DuckDB{}
	db2.open(path)!
	db2.query('SELECT x FROM t')!
	assert db2.get_first_row()['x'] == '42'
	db2.close()
}

fn test_open_with_bad_storage_version_fails() {
	mut db := DuckDB{}
	if _ := db.open_with(':memory:', storage_version: 'not-a-version') {
		assert false, 'expected an error'
	}
}
