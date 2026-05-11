import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/project.dart';
import 'project_detail_screen.dart';

class ProjectSearchScreen extends StatefulWidget {
  const ProjectSearchScreen({super.key});

  @override
  State<ProjectSearchScreen> createState() => _ProjectSearchScreenState();
}

class _ProjectSearchScreenState extends State<ProjectSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Project> _searchResults = [];
  bool _isLoading = false;

  void _onSearchChanged(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isLoading = false;
      });
      return;
    }

    setState(() => _isLoading = true);
    final results = await DatabaseHelper.instance.searchProjects(query.trim());
    setState(() {
      _searchResults = results;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: '프로젝트명 또는 발주처 검색...',
            border: InputBorder.none,
            hintStyle: TextStyle(color: theme.colorScheme.primary.withOpacity(0.6)),
          ),
          style: TextStyle(color: theme.colorScheme.primary, fontSize: 18, fontWeight: FontWeight.w500),
          autofocus: true,
          onChanged: _onSearchChanged,
        ),
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: theme.colorScheme.primary),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _searchResults.isEmpty && _searchController.text.isNotEmpty
              ? const Center(child: Text('검색 결과가 없습니다.'))
              : _searchResults.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search, size: 64, color: Colors.grey[300]),
                          const SizedBox(height: 16),
                          Text('찾으시는 프로젝트명을 입력하세요.', style: TextStyle(color: Colors.grey[500])),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(top: 8),
                      itemCount: _searchResults.length,
                      itemBuilder: (context, index) {
                        final project = _searchResults[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.folder_special_outlined),
                            ),
                            title: Text(
                              project.title,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(project.client?.isNotEmpty == true 
                                ? '발주처: ${project.client}' 
                                : '발주처 미지정'),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ProjectDetailScreen(project: project),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
    );
  }
}
