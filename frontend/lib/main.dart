import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:bitsdojo_window/bitsdojo_window.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';

Future<List<dynamic>> fetchDataFromUrl(String url) async {
  final response = await http.get(Uri.parse(url));
  if (response.statusCode == 200) {
    return json.decode(response.body);
  } else {
    throw Exception('Failed to load data from $url');
  }
}

// Grid widget for a tab
class GridTab extends StatelessWidget {
  final String url;
  GridTab({required this.url});

  @override
  Widget build(BuildContext context) {
    final windowsize = MediaQuery.of(context).size;
    return FutureBuilder<List<dynamic>>(
      future: fetchDataFromUrl(url),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(child: Text('No data'));
        }

        final data = snapshot.data!;
        return GridView.builder(
          padding: EdgeInsets.all(8),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: windowsize.width ~/ 200,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: data.length,
          itemBuilder: (context, index) {
            final item = data[index]; // ["Name", "Time"]
            final name = item[0];
            final time = item[1];

            return Container(
              padding: EdgeInsets.all(8),
              color: Color(0xFF617887),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 28),
                  ),
                  SizedBox(height: 4),
                  Text(
                    "Príchod: $time",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFFfa9e1c), fontSize: 20),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// Main widget with tabs
class GridWithTabs extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2, // Number of tabs
      child: Scaffold(
        backgroundColor: Color(0xFFAEAEAE),
        appBar: AppBar(
          backgroundColor: Color(0xFFAEAEAE),
          centerTitle: true,
          leading: MediaQuery.of(context).size.width <= 600
              ? SizedBox(width: kToolbarHeight) // reserve space
              : null,
          title: MediaQuery.of(context).size.width > 600
              ? Text('Zamestnanci', style: TextStyle(fontSize: 60))
              : Image.asset('assets/logo.png', height: 40),
          actions: MediaQuery.of(context).size.width > 600 ? [/* logo */] : [],
          bottom: TabBar(
            labelStyle: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ), // selected tab
            unselectedLabelStyle: TextStyle(fontSize: 24), // unselected tabs
            labelColor: Colors.blue,
            unselectedLabelColor: Colors.black,
            tabs: [
              Tab(text: 'Prítomní'),
              Tab(text: 'Obed'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            GridTab(url: 'http://192.168.2.16:8080/data?query=pritomni'),
            GridTab(url: 'http://192.168.2.16:8080/data?query=obed'),
          ],
        ),
      ),
    );
  }
}

// Entry point
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Amicus Entry System',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: GridWithTabs(),
    ),
  );
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    doWhenWindowReady(() {
      final win = appWindow;
      win.minSize = const Size(800, 600); // optional bigger minimum
      win.alignment = Alignment.center;
      win.show();
    });
  }
}
