import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/person.dart';

class PersonCard extends StatefulWidget {
  final Person person;

  const PersonCard({super.key, required this.person});

  @override
  State<PersonCard> createState() => _PersonCardState();
}

class _PersonCardState extends State<PersonCard> {
  List<Map<String, dynamic>> _projects = [];
  bool _isLoadingProjects = false;
  bool _isExpanded = false;

  Future<void> _fetchProjects() async {
    if (_projects.isNotEmpty || widget.person.name.isEmpty) return;
    
    setState(() => _isLoadingProjects = true);
    final projects = await DatabaseHelper.instance.getPersonProjects(widget.person.name);
    setState(() {
      _projects = projects;
      _isLoadingProjects = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Construct display subtitle incorporating all rich information if available
    final String affiliation = [
      if (widget.person.company != null && widget.person.company!.isNotEmpty) widget.person.company,
      if (widget.person.department != null && widget.person.department!.isNotEmpty) widget.person.department,
      if (widget.person.position != null && widget.person.position!.isNotEmpty) widget.person.position,
    ].join(' ').trim();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        onExpansionChanged: (expanded) {
          setState(() => _isExpanded = expanded);
          if (expanded) {
            _fetchProjects();
          }
        },
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
          child: Text(
            widget.person.name.isNotEmpty ? widget.person.name.substring(0, 1) : '?',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          widget.person.name,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (affiliation.isNotEmpty)
                Text(
                  affiliation,
                  style: TextStyle(color: Colors.grey[800], fontSize: 13),
                ),
              const SizedBox(height: 2),
              Row(
                children: [
                  if (widget.person.phone != null && widget.person.phone!.isNotEmpty) ...[
                    const Icon(Icons.phone, size: 12, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      widget.person.phone!,
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                  if ((widget.person.phone != null && widget.person.phone!.isNotEmpty) &&
                      (widget.person.email != null && widget.person.email!.isNotEmpty))
                    const Text('  |  ', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  if (widget.person.email != null && widget.person.email!.isNotEmpty) ...[
                    const Icon(Icons.email_outlined, size: 12, color: Colors.grey),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        widget.person.email!,
                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        shape: const Border(), // Removes expansion borders
        children: [
          const Divider(height: 1),
          if (_isLoadingProjects)
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
            )
          else if (_projects.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 24.0),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: Colors.amber[700]),
                  const SizedBox(width: 8),
                  Text('참여한 프로젝트 기록이 없습니다.', style: TextStyle(color: Colors.grey[600])),
                ],
              ),
            )
          else
            Container(
              color: Colors.grey[50],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 16, top: 8),
                    child: Text('참여 이력', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                  ),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _projects.length,
                    separatorBuilder: (context, index) => const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (context, index) {
                      final project = _projects[index];
                      final String startDate = project['start_date'] != null 
                          ? project['start_date'].toString().split('T').first 
                          : '미정';
                      final String fieldInfo = project['field'] != null ? '[${project['field']}] ' : '';
                      
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
                        dense: true,
                        title: Text(
                          project['title'],
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${fieldInfo}담당: ${project['role'] ?? '미지정'}  •  시작일: $startDate',
                          style: const TextStyle(fontSize: 11),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
