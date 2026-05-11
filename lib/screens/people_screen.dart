import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/person.dart';
import '../widgets/person_card.dart';

class PeopleScreen extends StatefulWidget {
  const PeopleScreen({super.key});

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  List<Person> _peopleList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPeople();
  }

  Future<void> _loadPeople() async {
    setState(() => _isLoading = true);
    // Database returns sorted by name ASC already
    final results = await DatabaseHelper.instance.readAllPeople();
    setState(() {
      _peopleList = results;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _peopleList.isEmpty
            ? const Center(child: Text('등록된 연락처가 없습니다.'))
            : RefreshIndicator(
                onRefresh: _loadPeople,
                child: ListView.builder(
                  padding: const EdgeInsets.only(top: 12, bottom: 20),
                  itemCount: _peopleList.length,
                  itemBuilder: (context, index) {
                    final person = _peopleList[index];
                    return PersonCard(person: person);
                  },
                ),
              );
  }
}
