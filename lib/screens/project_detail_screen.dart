import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../database/database_helper.dart';
import '../models/project.dart';
import '../models/person.dart';
import '../models/project_member.dart';

class ProjectDetailScreen extends StatefulWidget {
  final Project project;

  const ProjectDetailScreen({super.key, required this.project});

  @override
  State<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends State<ProjectDetailScreen> {
  List<Map<String, dynamic>> _members = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshMembers();
  }

  Future<void> _refreshMembers() async {
    setState(() => _isLoading = true);
    if (widget.project.id != null) {
      _members = await DatabaseHelper.instance.getProjectMembersWithDetails(widget.project.id!);
    }
    setState(() => _isLoading = false);
  }

  Future<void> _addMember() async {
    // 1. 권한 요청
    final status = await FlutterContacts.permissions.request(PermissionType.read);
    if (status == PermissionStatus.granted || status == PermissionStatus.limited) {
      // 2. 외부 픽커(기본 연락처 앱) 띄우기
      final String? selectedId = await FlutterContacts.native.showPicker();
      
      if (selectedId != null) {
        // 상세 연락처 정보 가져오기
        final Contact? contact = await FlutterContacts.get(selectedId, properties: {
          ContactProperty.phone,
          ContactProperty.organization,
          ContactProperty.email
        });
        
        if (contact != null) {
          // 연락처 기본 정보 및 조직 정보 추출
          final String name = contact.displayName ?? '';
          final String contactId = contact.id ?? '';
          
          final String? initPhone = contact.phones.isNotEmpty ? contact.phones.first.number : null;
          final String? initEmail = contact.emails.isNotEmpty ? contact.emails.first.address : null;
          
          String? initCompany;
          String? initDepartment;
          String? initPosition;
          
          if (contact.organizations.isNotEmpty) {
            initCompany = contact.organizations.first.name;
            initDepartment = contact.organizations.first.departmentName;
            initPosition = contact.organizations.first.jobTitle;
          }

          // 3. 추가 정보 입력 다이얼로그 띄우기 (연락처 기반 자동 채우기 포함)
          if (mounted) {
            final result = await _showRoleDialog(
              contactName: name,
              initialCompany: initCompany,
              initialDepartment: initDepartment,
              initialPosition: initPosition,
              initialPhone: initPhone,
              initialEmail: initEmail,
            );
            
            if (result != null) {
              final String role = result['role'] ?? '';
              final String company = result['company'] ?? '';
              final String department = result['department'] ?? '';
              final String position = result['position'] ?? '';
              final String phone = result['phone'] ?? '';
              final String email = result['email'] ?? '';
              final String field = result['field'] ?? '';
              
              // 4. DB에 저장
              // 먼저 Person 생성 또는 찾기 (업데이트 로직이 필요할 수 있으나 여기선 단순 새로고침 형태로 저장 가능하게 설계됨)
              final newPerson = Person(
                contactId: contactId,
                name: name,
                phone: phone.isNotEmpty ? phone : null,
                company: company.isNotEmpty ? company : null,
                position: position.isNotEmpty ? position : null,
                department: department.isNotEmpty ? department : null,
                email: email.isNotEmpty ? email : null,
              );
              
              final personId = await DatabaseHelper.instance.createPerson(newPerson);
              
              // 그 다음 ProjectMember로 등록
              final newMember = ProjectMember(
                projectId: widget.project.id!,
                personId: personId,
                role: role.isNotEmpty ? role : null,
                field: field.isNotEmpty ? field : null,
              );
              
              await DatabaseHelper.instance.addProjectMember(newMember);
              
              // 목록 새로고침
              _refreshMembers();
            }
          }
        }
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('연락처 접근 권한이 필요합니다.')),
        );
      }
    }
  }

  Future<Map<String, String>?> _showRoleDialog({
    required String contactName,
    String? initialCompany,
    String? initialDepartment,
    String? initialPosition,
    String? initialPhone,
    String? initialEmail,
  }) {
    final TextEditingController companyController = TextEditingController(text: initialCompany);
    final TextEditingController departmentController = TextEditingController(text: initialDepartment);
    final TextEditingController positionController = TextEditingController(text: initialPosition);
    final TextEditingController roleController = TextEditingController();
    final TextEditingController phoneController = TextEditingController(text: initialPhone);
    final TextEditingController emailController = TextEditingController(text: initialEmail);
    
    String? selectedField;

    final List<String> fieldOptions = [
      '발주처', '철도분야', '도로분야', '구조분야', '지반분야', '터널분야', 
      '상하수도분야', '수자원분야', '교통분야', '관계기관', '협의기관', '외주분야'
    ];

    return showDialog<Map<String, String>>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('$contactName 님의 추가 정보'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: '분야선택',
                      ),
                      value: selectedField,
                      items: fieldOptions.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setState(() {
                          selectedField = newValue;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: companyController,
                      decoration: const InputDecoration(
                        labelText: '회사명',
                        hintText: '예: 주식회사 에이비씨',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: departmentController,
                      decoration: const InputDecoration(
                        labelText: '부서명',
                        hintText: '예: 설계1본부',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: positionController,
                      decoration: const InputDecoration(
                        labelText: '직급',
                        hintText: '예: 부장, 책임연구원',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: roleController,
                      decoration: const InputDecoration(
                        labelText: '담당 업무 (이 프로젝트에서의 역할)',
                        hintText: '예: 구조설계 총괄',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: phoneController,
                      decoration: const InputDecoration(
                        labelText: '전화번호',
                      ),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: emailController,
                      decoration: const InputDecoration(
                        labelText: '이메일',
                      ),
                      keyboardType: TextInputType.emailAddress,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('취소'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop({
                    'field': selectedField ?? '',
                    'company': companyController.text.trim(),
                    'department': departmentController.text.trim(),
                    'position': positionController.text.trim(),
                    'role': roleController.text.trim(),
                    'phone': phoneController.text.trim(),
                    'email': emailController.text.trim(),
                  }),
                  child: const Text('저장'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  Future<void> _removeMember(int memberId) async {
    await DatabaseHelper.instance.removeProjectMember(memberId);
    _refreshMembers();
  }

  Future<void> _shareExcel() async {
    if (_members.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('공유할 참여자가 없습니다.')),
      );
      return;
    }

    // 엑셀 생성
    var excel = Excel.createExcel();
    Sheet sheetObject = excel['Sheet1'];

    // 헤더 추가
    sheetObject.appendRow([
      TextCellValue('분야'),
      TextCellValue('이름'),
      TextCellValue('소속(회사)'),
      TextCellValue('부서'),
      TextCellValue('직급'),
      TextCellValue('담당 업무'),
      TextCellValue('전화번호'),
      TextCellValue('이메일'),
    ]);

    // 데이터 추가
    for (var member in _members) {
      sheetObject.appendRow([
        TextCellValue(member['field']?.toString() ?? ''),
        TextCellValue(member['name']?.toString() ?? ''),
        TextCellValue(member['company']?.toString() ?? ''),
        TextCellValue(member['department']?.toString() ?? ''),
        TextCellValue(member['position']?.toString() ?? ''),
        TextCellValue(member['role']?.toString() ?? ''),
        TextCellValue(member['phone']?.toString() ?? ''),
        TextCellValue(member['email']?.toString() ?? ''),
      ]);
    }

    // 임시 디렉토리에 저장
    final directory = await getTemporaryDirectory();
    final String sanitizedProjectName = widget.project.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final String filePath = '${directory.path}/${sanitizedProjectName}_참여자명단.xlsx';
    final File file = File(filePath);

    final fileBytes = excel.save();
    if (fileBytes != null) {
      await file.writeAsBytes(fileBytes);
      
      // 공유
      if (mounted) {
        await Share.shareXFiles(
          [XFile(filePath)],
          text: '${widget.project.title} 프로젝트 참여자 명단입니다.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.project.title),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _members.isEmpty
              ? const Center(child: Text('등록된 참여자가 없습니다.\n+ 버튼을 눌러 추가해주세요.', textAlign: TextAlign.center))
              : ListView.builder(
                  itemCount: _members.length,
                  itemBuilder: (context, index) {
                    final member = _members[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(member['name'].toString().substring(0, 1)),
                        ),
                        title: Text(
                          member['name'],
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (member['field'] != null && member['field'].toString().isNotEmpty)
                              Text('분야: ${member['field']}', style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.blueGrey)),
                            
                            // 소속 + 부서 + 직급 조립해서 한줄 혹은 깔끔하게 보여주기
                            if ((member['company'] != null && member['company'].toString().isNotEmpty) || 
                                (member['department'] != null && member['department'].toString().isNotEmpty) ||
                                (member['position'] != null && member['position'].toString().isNotEmpty))
                              Text([
                                if (member['company'] != null && member['company'].toString().isNotEmpty) member['company'],
                                if (member['department'] != null && member['department'].toString().isNotEmpty) member['department'],
                                if (member['position'] != null && member['position'].toString().isNotEmpty) member['position'],
                              ].join(' ')),

                            if (member['role'] != null && member['role'].toString().isNotEmpty)
                              Text('담당: ${member['role']}'),
                            
                            if (member['phone'] != null && member['phone'].toString().isNotEmpty)
                              Text('연락처: ${member['phone']}'),

                            if (member['email'] != null && member['email'].toString().isNotEmpty)
                              Text('이메일: ${member['email']}'),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('참여자 삭제'),
                                content: const Text('이 참여자를 프로젝트에서 제외하시겠습니까?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('취소'),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      _removeMember(member['member_id']);
                                    },
                                    child: const Text('삭제', style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addMember,
        child: const Icon(Icons.person_add),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: ElevatedButton.icon(
            onPressed: _members.isEmpty ? null : _shareExcel,
            icon: const Icon(Icons.share),
            label: const Text('카톡 공유 (엑셀)'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ),
    );
  }
}
