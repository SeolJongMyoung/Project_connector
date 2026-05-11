import 'package:flutter/material.dart';
import 'database/database_helper.dart';
import 'models/project.dart';
import 'screens/project_detail_screen.dart';
import 'screens/search_screen.dart';
import 'screens/people_screen.dart';
import 'screens/project_search_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Project Connecter',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueAccent),
        useMaterial3: true,
      ),
      home: const ProjectListScreen(),
    );
  }
}

class ProjectListScreen extends StatefulWidget {
  const ProjectListScreen({super.key});

  @override
  State<ProjectListScreen> createState() => _ProjectListScreenState();
}

class _ProjectListScreenState extends State<ProjectListScreen> {
  List<Project> _projects = [];
  bool _isLoading = true;
  int _selectedIndex = 1; // 기본값 '홈'

  @override
  void initState() {
    super.initState();
    _refreshProjects();
  }

  Future<void> _refreshProjects() async {
    setState(() => _isLoading = true);
    _projects = await DatabaseHelper.instance.readAllProjects();
    setState(() => _isLoading = false);
  }

  void _showAddProjectDialog() {
    final titleController = TextEditingController();
    final clientController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('새 프로젝트 추가'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: '과업명 (필수)'),
              ),
              TextField(
                controller: clientController,
                decoration: const InputDecoration(labelText: '발주처'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('취소'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleController.text.trim().isEmpty) return;

                final project = Project(
                  title: titleController.text.trim(),
                  client: clientController.text.trim(),
                  startDate: DateTime.now().toIso8601String(),
                );

                await DatabaseHelper.instance.createProject(project);
                if (context.mounted) Navigator.pop(context);
                _refreshProjects();
              },
              child: const Text('저장'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProjectListView() {
    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 20, 16, 12),
                child: Text(
                  '프로젝트 목록',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Expanded(
                child: _projects.isEmpty
                    ? const Center(child: Text('등록된 프로젝트가 없습니다.'))
                    : ListView.builder(
                        itemCount: _projects.length,
                        itemBuilder: (context, index) {
                          final project = _projects[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: ListTile(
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
              ),
            ],
          );
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return const Center(child: Text('메뉴(대시보드) 화면 준비 중'));
      case 1:
        return _buildProjectListView();
      case 2:
        return const Center(child: Text('알림 화면 준비 중'));
      case 3:
        return const PeopleScreen();
      case 4:
        return const Center(child: Text('설정 화면 준비 중'));
      default:
        return const SizedBox();
    }
  }

  PreferredSizeWidget _buildAppBar() {
    switch (_selectedIndex) {
      case 1:
        return AppBar(
          title: Row(
            children: [
              Icon(
                Icons.connect_without_contact_rounded,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'PROJECT CONNECTOR',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: Theme.of(context).colorScheme.primary,
                  fontSize: 20,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          actions: [
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ProjectSearchScreen()),
                );
              },
            ),
          ],
        );
      case 3:
        return AppBar(
          title: const Text('전체 연락처', style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Theme.of(context).colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          actions: [
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SearchScreen()),
                );
              },
            ),
          ],
        );
      case 0:
        return AppBar(title: const Text('대시보드', style: TextStyle(fontWeight: FontWeight.bold)));
      case 2:
        return AppBar(title: const Text('알림', style: TextStyle(fontWeight: FontWeight.bold)));
      case 4:
        return AppBar(title: const Text('설정', style: TextStyle(fontWeight: FontWeight.bold)));
      default:
        return AppBar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: _buildBody(),
      floatingActionButton: _selectedIndex == 1 
          ? FloatingActionButton(
              onPressed: _showAddProjectDialog,
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          showSelectedLabels: false,
          showUnselectedLabels: false,
          selectedItemColor: Colors.grey[700],
          unselectedItemColor: Colors.grey[400],
          iconSize: 28,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.grid_view_outlined),
              activeIcon: Icon(Icons.grid_view_rounded),
              label: '메뉴',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: '홈',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.notifications_outlined),
              activeIcon: Icon(Icons.notifications_rounded),
              label: '알림',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: '사람',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              activeIcon: Icon(Icons.settings_rounded),
              label: '설정',
            ),
          ],
        ),
      ),
    );
  }
}
