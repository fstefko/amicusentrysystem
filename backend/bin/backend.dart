// ignore_for_file: non_constant_identifier_names

import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:mysql_client/mysql_client.dart';
import 'dart:convert';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:intl/intl.dart';

final IPADDRESS = InternetAddress('0.0.0.0');
final PORT = 8080;

int findMidnight() {
  final time = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  return time - (time % 86400);
}

void initializeTimeZones() {
  tz.initializeTimeZones();
}

String convertTime(int unixTime) {
  initializeTimeZones();
  DateTime dateUtc =
      DateTime.fromMillisecondsSinceEpoch(unixTime * 1000, isUtc: true);

  tz.Location bratislava = tz.getLocation('Europe/Bratislava');
  tz.TZDateTime dateCET = tz.TZDateTime.from(dateUtc, bratislava);

  String timeCET = DateFormat('HH:mm:ss').format(dateCET);
  return (timeCET);
}

Future<void> main() async {
  final conn = await MySQLConnection.createConnection(
    host: "localhost",
    port: 2525,
    userName: "test",
    password: "admin123",
    databaseName: "ams",
  );
  await conn.connect();

  final router = Router();

  router.get('/data', (Request req) async {
    final query = req.url.queryParameters['query'];
    var peopleInBuilding = <int, int>{};
    final midnight = findMidnight();
    final results = await conn.execute(
        "SELECT uid,iid,type,date FROM inters_data WHERE date > :date",
        {'date': midnight});
    final data = results.rows
        .map((row) => {
              "uid": row.colAt(0),
              "iid": row.colAt(1),
              "type": row.colAt(2),
              "date": row.colAt(3)
            })
        .toList();

    if (query == 'obed') {
      for (var d in data) {
        if (int.parse(d['iid'].toString()) == 2) {
          if (int.parse(d['type'].toString()) == 1) {
            peopleInBuilding[int.parse(d['uid'].toString())] =
                int.parse(d['date'].toString());
          } else {
            try {
              peopleInBuilding.remove(int.parse(d['uid'].toString()));
            } catch (e) {
              print(e);
            }
          }
        }
      }
    } else {
      for (var d in data) {
        if (int.parse(d['iid'].toString()) == 1) {
          if (int.parse(d['type'].toString()) == 1) {
            peopleInBuilding[int.parse(d['uid'].toString())] =
                int.parse(d['date'].toString());
          } else {
            try {
              peopleInBuilding.remove(int.parse(d['uid'].toString()));
            } catch (e) {
              print(e);
            }
          }
        }

        if (int.parse(d['iid'].toString()) == 2) {
          if (int.parse(d['type'].toString()) == 1) {
            try {
              peopleInBuilding.remove(int.parse(d['uid'].toString()));
            } catch (e) {
              print(e);
            }
          }
        }
      }
    }

    List<List<String>> peoplefinal = [];
    for (var person in peopleInBuilding.entries) {
      var persondata = await conn.execute(
          "SELECT name,surname FROM people WHERE uid = :person",
          {'person': person.key});
      peoplefinal.add([
        "${persondata.rows.first.colAt(0).toString()} ${persondata.rows.first.colAt(1).toString()}",
        convertTime(person.value)
      ]);
    }

    return Response.ok(json.encode(peoplefinal),
        headers: {"Content-Type": "application/json"});
  });

  final handler = Pipeline().addMiddleware(logRequests()).addHandler(router);

  final server = await serve(handler, IPADDRESS, PORT);
  print('✅ Server running on http://${server.address.host}:${server.port}');
}
