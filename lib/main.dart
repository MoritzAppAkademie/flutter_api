import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const DogApp());

class DogApp extends StatelessWidget {
  const DogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dog API App',
      theme: ThemeData(useMaterial3: true),
      home: const DogHomePage(),
    );
  }
}

class BreedOption {
  final String display;
  final String apiPath;
  const BreedOption({required this.display, required this.apiPath});

  @override
  String toString() => display;
}

class DogHomePage extends StatefulWidget {
  const DogHomePage({super.key});

  @override
  State<DogHomePage> createState() => _DogHomePageState();
}

class _DogHomePageState extends State<DogHomePage> {
  late Future<List<BreedOption>> _breedsFuture;
  BreedOption? _selectedBreed;
  String? _imageUrl;
  bool _loadingImage = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _breedsFuture = _fetchBreeds();
  }

  Future<List<BreedOption>> _fetchBreeds() async {
    final uri = Uri.parse("https://dog.ceo/api/breeds/list/all");
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception("Fehler beim Laden der Liste: ${res.statusCode}");
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final message = data["message"] as Map<String, dynamic>;

    final List<BreedOption> list = [];
    for (final entry in message.entries) {
      final breed = entry.key;
      final subs = (entry.value as List).cast<dynamic>().cast<String>();
      if (subs.isEmpty) {
        list.add(
          BreedOption(display: _titlecase(breed), apiPath: breed.toLowerCase()),
        );
      } else {
        for (final sub in subs) {
          list.add(
            BreedOption(
              display: "${_titlecase(breed)} ${_titlecase(sub)}",
              apiPath: "${breed.toLowerCase()}/${sub.toLowerCase()}",
            ),
          );
        }
      }
    }

    list.sort((a, b) => a.display.compareTo(b.display));

    return list;
  }

  Future<void> _loadRandomImageForSelectedBreed() async {
    if (_selectedBreed == null) return;
    setState(() {
      _loadingImage = true;
      _error = null;
    });
    try {
      final uri = Uri.parse(
        "https://dog.ceo/api/breed/${_selectedBreed!.apiPath}/images/random",
      );
      final res = await http.get(uri);
      if (res.statusCode != 200) {
        throw Exception();
      }
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final url = data["message"] as String?;
      if (url == null || url.isEmpty) {
        throw Exception();
      }
      setState(() => _imageUrl = url);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loadingImage = false);
    }
  }

  static String _titlecase(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Dog API App")),
      body: FutureBuilder<List<BreedOption>>(
        future: _breedsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Fehler: ${snapshot.error}"));
          }

          final breeds = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                DropdownButtonFormField<BreedOption>(
                  value: _selectedBreed,
                  items: breeds
                      .map(
                        (b) =>
                            DropdownMenuItem(value: b, child: Text(b.display)),
                      )
                      .toList(),
                  onChanged: (val) {
                    setState(() => _selectedBreed = val);
                  },
                  decoration: const InputDecoration(
                    labelText: "Rasse auswählen",
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Center(
                    child: _loadingImage
                        ? const CircularProgressIndicator()
                        : _error != null
                        ? Text(_error!, textAlign: TextAlign.center)
                        : _imageUrl == null
                        ? const Text("Wähle eine Rasse aus")
                        : ClipRRect(
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: Image.network(
                                _imageUrl!,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _selectedBreed == null || _loadingImage
                        ? null
                        : _loadRandomImageForSelectedBreed,
                    icon: const Icon(Icons.refresh),
                    label: const Text("Neues Bild"),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
