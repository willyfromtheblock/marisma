import 'package:marisma/src/orm/surreal_orm.dart';
import 'package:marisma/src/parsers/parser_models.dart';

// After initial sync the utxo table event recomputes and UPDATEs the address
// record on every write, so parallel writes to the same address collide in
// RocksDB ("Resource busy") until retries run out. Only go parallel before it.
Future<void> writeOrmWriteable(
  SurrealORM orm,
  OrmWriteable parsed, {
  bool parallel = false,
}) async {
  if (parallel) {
    await Future.wait([
      ...parsed.addressesToCreate.map(orm.createAddress),
      ...parsed.utxosToCreateOrUpdate
          .map((utxo) => orm.createOrUpdateUtxo(utxo: utxo)),
      ...parsed.utxoToSpend.map(
        (utxo) => orm.spendUtxo(utxoId: utxo.$1, blockHeight: utxo.$2),
      ),
    ]);
    return;
  }
  for (final addr in parsed.addressesToCreate) {
    await orm.createAddress(addr);
  }
  for (final utxo in parsed.utxosToCreateOrUpdate) {
    await orm.createOrUpdateUtxo(utxo: utxo);
  }
  for (final utxo in parsed.utxoToSpend) {
    await orm.spendUtxo(utxoId: utxo.$1, blockHeight: utxo.$2);
  }
}
