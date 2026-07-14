import 'package:flutter/material.dart';

// ── Data model ──────────────────────────────────────────────────────────────

class Employee {
  final String id;
  final String name;
  final String department;
  final String role;
  final String email;
  final String avatarInitials;
  final bool isActive;
  final String joinDate;

  const Employee({
    required this.id,
    required this.name,
    required this.department,
    required this.role,
    required this.email,
    required this.avatarInitials,
    required this.isActive,
    required this.joinDate,
  });
}

// ── Sample data ──────────────────────────────────────────────────────────────

const List<Employee> _sampleEmployees = [
  Employee(id: 'E001', name: 'Ama Owusu',       department: 'Engineering',  role: 'Senior Engineer',    email: 'ama@company.com',     avatarInitials: 'AO', isActive: true,  joinDate: 'Jan 2021'),
  Employee(id: 'E002', name: 'Kofi Mensah',     department: 'Product',      role: 'Product Manager',    email: 'kofi@company.com',    avatarInitials: 'KM', isActive: true,  joinDate: 'Mar 2020'),
  Employee(id: 'E003', name: 'Abena Asante',    department: 'Design',       role: 'UI/UX Designer',     email: 'abena@company.com',   avatarInitials: 'AA', isActive: true,  joinDate: 'Jul 2022'),
  Employee(id: 'E004', name: 'Yaw Darko',       department: 'Finance',      role: 'Financial Analyst',  email: 'yaw@company.com',     avatarInitials: 'YD', isActive: false, joinDate: 'Feb 2019'),
  Employee(id: 'E005', name: 'Akosua Boateng',  department: 'Engineering',  role: 'Junior Engineer',    email: 'akosua@company.com',  avatarInitials: 'AB', isActive: true,  joinDate: 'Sep 2023'),
  Employee(id: 'E006', name: 'Kwame Frimpong',  department: 'HR',           role: 'HR Specialist',      email: 'kwame@company.com',   avatarInitials: 'KF', isActive: true,  joinDate: 'Nov 2022'),
  Employee(id: 'E007', name: 'Efua Nkrumah',   department: 'Marketing',    role: 'Marketing Lead',     email: 'efua@company.com',    avatarInitials: 'EN', isActive: true,  joinDate: 'Apr 2021'),
  Employee(id: 'E008', name: 'Nana Adjei',      department: 'Finance',      role: 'Accountant',         email: 'nana@company.com',    avatarInitials: 'NA', isActive: false, joinDate: 'Jun 2018'),
];

// ── Palette & theme constants ────────────────────────────────────────────────

const _navy       = Color(0xFF0F1F3D);
const _navyLight  = Color(0xFF1A3260);
const _gold       = Color(0xFFF5A623);
const _goldSoft   = Color(0xFFFFF3DC);
const _surface    = Color(0xFFF7F8FC);
const _cardBg     = Color(0xFFFFFFFF);
const _textPrim   = Color(0xFF0F1F3D);
const _textSec    = Color(0xFF6B7A99);
const _green      = Color(0xFF2ECC71);
const _red        = Color(0xFFE74C3C);

// ── Department accent colours ────────────────────────────────────────────────

Color _deptColor(String dept) {
  switch (dept) {
    case 'Engineering': return const Color(0xFF3498DB);
    case 'Product':     return const Color(0xFF9B59B6);
    case 'Design':      return const Color(0xFFE67E22);
    case 'Finance':     return const Color(0xFF2ECC71);
    case 'HR':          return const Color(0xFFE74C3C);
    case 'Marketing':   return const Color(0xFF1ABC9C);
    default:            return _gold;
  }
}

// ── Widget ───────────────────────────────────────────────────────────────────

class Loppp extends StatefulWidget {
  const Loppp({super.key});

  @override
  State<Loppp> createState() => _LopppState();
}

class _LopppState extends State<Loppp> {
  final _searchController = TextEditingController();

  String _searchQuery      = '';
  String _selectedDept     = 'All';
  String _selectedStatus   = 'All';
  bool   _showAddDialog    = false;

  List<Employee> _employees = List.from(_sampleEmployees);

  // ── Derived lists ──────────────────────────────────────────────────────────

  List<String> get _departments {
    final depts = _employees.map((e) => e.department).toSet().toList()..sort();
    return ['All', ...depts];
  }

  List<Employee> get _filtered {
    return _employees.where((e) {
      final q = _searchQuery.toLowerCase();
      final matchSearch = q.isEmpty ||
          e.name.toLowerCase().contains(q) ||
          e.role.toLowerCase().contains(q) ||
          e.email.toLowerCase().contains(q) ||
          e.department.toLowerCase().contains(q);
      final matchDept   = _selectedDept   == 'All' || e.department == _selectedDept;
      final matchStatus = _selectedStatus == 'All' ||
          (_selectedStatus == 'Active'   &&  e.isActive) ||
          (_selectedStatus == 'Inactive' && !e.isActive);
      return matchSearch && matchDept && matchStatus;
    }).toList();
  }

  int get _activeCount   => _employees.where((e) => e.isActive).length;
  int get _inactiveCount => _employees.length - _activeCount;

  // ── Helpers ────────────────────────────────────────────────────────────────

  void _showEmployeeDetail(Employee emp) {
    showDialog(
      context: context,
      builder: (_) => _EmployeeDetailDialog(employee: emp),
    );
  }

  void _deleteEmployee(String id) {
    setState(() => _employees.removeWhere((e) => e.id == id));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Employee removed.'),
        backgroundColor: _navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: _surface,
      body: Row(
        children: [
          // ── Sidebar ──────────────────────────────────────────────────────
          _Sidebar(
            departments:    _departments,
            selectedDept:   _selectedDept,
            onDeptChanged:  (d) => setState(() => _selectedDept = d),
            totalCount:     _employees.length,
            activeCount:    _activeCount,
            inactiveCount:  _inactiveCount,
          ),

          // ── Main content ─────────────────────────────────────────────────
          Expanded(
            child: Column(
              children: [
                _TopBar(
                  controller:       _searchController,
                  onSearchChanged:  (v) => setState(() => _searchQuery = v),
                  selectedStatus:   _selectedStatus,
                  onStatusChanged:  (v) => setState(() => _selectedStatus = v!),
                  onAddTap:         () => setState(() => _showAddDialog = true),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? _EmptyState(query: _searchQuery)
                      : _EmployeeGrid(
                    employees:  filtered,
                    onTap:      _showEmployeeDetail,
                    onDelete:   _deleteEmployee,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),

      // ── FAB (mobile) ─────────────────────────────────────────────────────
      floatingActionButton: MediaQuery.of(context).size.width < 800
          ? FloatingActionButton(
        backgroundColor: _gold,
        foregroundColor: _navy,
        onPressed: () => setState(() => _showAddDialog = true),
        child: const Icon(Icons.add),
      )
          : null,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

// ── Sidebar ──────────────────────────────────────────────────────────────────

class _Sidebar extends StatelessWidget {
  final List<String> departments;
  final String       selectedDept;
  final ValueChanged<String> onDeptChanged;
  final int totalCount, activeCount, inactiveCount;

  const _Sidebar({
    required this.departments,
    required this.selectedDept,
    required this.onDeptChanged,
    required this.totalCount,
    required this.activeCount,
    required this.inactiveCount,
  });

  @override
  Widget build(BuildContext context) {
    // Hide sidebar on narrow screens
    if (MediaQuery.of(context).size.width < 800) return const SizedBox.shrink();

    return Container(
      width: 220,
      color: _navy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo area
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 28),
            child: Row(children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.people_alt_rounded, color: _navy, size: 20),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('EmpBase', style: TextStyle(
                  color: Colors.white, fontSize: 18,
                  fontWeight: FontWeight.w700, letterSpacing: 0.5,
                )),
              ),
            ]),
          ),

          // Stats
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(children: [
              _StatChip(label: 'Total',    value: totalCount,    color: Colors.white70),
              const SizedBox(height: 6),
              _StatChip(label: 'Active',   value: activeCount,   color: _green),
              const SizedBox(height: 6),
              _StatChip(label: 'Inactive', value: inactiveCount, color: _red),
            ]),
          ),

          const SizedBox(height: 28),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text('DEPARTMENTS', style: TextStyle(
              color: Colors.white38, fontSize: 10,
              fontWeight: FontWeight.w700, letterSpacing: 1.4,
            )),
          ),
          const SizedBox(height: 8),

          // Department filter list
          ...departments.map((dept) {
            final selected = dept == selectedDept;
            return GestureDetector(
              onTap: () => onDeptChanged(dept),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: selected ? _gold.withOpacity(0.15) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: selected
                      ? Border(left: BorderSide(color: _gold, width: 3))
                      : null,
                ),
                child: Text(dept, style: TextStyle(
                  color: selected ? _gold : Colors.white60,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                )),
              ),
            );
          }),

          const Spacer(),
          const Divider(color: Colors.white12, height: 1),
          ListTile(
            leading: const Icon(Icons.settings_outlined, color: Colors.white38, size: 18),
            title: const Text('Settings', style: TextStyle(color: Colors.white38, fontSize: 13)),
            onTap: () {},
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final int    value;
  final Color  color;
  const _StatChip({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.06),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(children: [
      Text(label, style: TextStyle(color: Colors.white54, fontSize: 12)),
      const Spacer(),
      Text('$value', style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 14)),
    ]),
  );
}

// ── Top bar ──────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>  onSearchChanged;
  final String                selectedStatus;
  final ValueChanged<String?> onStatusChanged;
  final VoidCallback          onAddTap;

  const _TopBar({
    required this.controller,
    required this.onSearchChanged,
    required this.selectedStatus,
    required this.onStatusChanged,
    required this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _cardBg,
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Employee Directory', style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800,
                  color: _textPrim, letterSpacing: -0.5,
                )),
                SizedBox(height: 2),
                Text('Manage your team in one place', style: TextStyle(
                  fontSize: 13, color: _textSec,
                )),
              ],
            ),
            const Spacer(),
            // Add employee button
            ElevatedButton.icon(
              onPressed: onAddTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: _navy,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                elevation: 0,
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Employee', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            // Search
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search by name, role, email…',
                  hintStyle: const TextStyle(color: _textSec, fontSize: 13),
                  prefixIcon: const Icon(Icons.search, color: _textSec, size: 18),
                  filled: true,
                  fillColor: _surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Status filter
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedStatus,
                  items: const ['All', 'Active', 'Inactive']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 13))))
                      .toList(),
                  onChanged: onStatusChanged,
                  style: const TextStyle(color: _textPrim, fontSize: 13),
                  icon: const Icon(Icons.keyboard_arrow_down, size: 18, color: _textSec),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

// ── Employee grid ─────────────────────────────────────────────────────────────

class _EmployeeGrid extends StatelessWidget {
  final List<Employee>            employees;
  final ValueChanged<Employee>    onTap;
  final ValueChanged<String>      onDelete;

  const _EmployeeGrid({
    required this.employees,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final cols = w < 600 ? 1 : w < 1000 ? 2 : 3;

    return GridView.builder(
      padding: const EdgeInsets.all(24),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount:   cols,
        crossAxisSpacing: 16,
        mainAxisSpacing:  16,
        childAspectRatio: 1.55,
      ),
      itemCount: employees.length,
      itemBuilder: (_, i) => _EmployeeCard(
        employee: employees[i],
        onTap:    () => onTap(employees[i]),
        onDelete: () => onDelete(employees[i].id),
      ),
    );
  }
}

// ── Employee card ─────────────────────────────────────────────────────────────

class _EmployeeCard extends StatefulWidget {
  final Employee   employee;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _EmployeeCard({
    required this.employee,
    required this.onTap,
    required this.onDelete,
  });

  @override
  State<_EmployeeCard> createState() => _EmployeeCardState();
}

class _EmployeeCardState extends State<_EmployeeCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final emp   = widget.employee;
    final deptC = _deptColor(emp.department);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      cursor:  SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(
              color: _hovered
                  ? _navy.withOpacity(0.12)
                  : Colors.black.withOpacity(0.05),
              blurRadius: _hovered ? 20 : 8,
              offset: const Offset(0, 4),
            )],
            border: Border.all(
              color: _hovered ? deptC.withOpacity(0.4) : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(children: [
            // Coloured dept bar
            Container(
              height: 5,
              decoration: BoxDecoration(
                color: deptC,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              ),
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      // Avatar
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: deptC.withOpacity(0.15),
                        child: Text(emp.avatarInitials, style: TextStyle(
                          color: deptC, fontWeight: FontWeight.w700, fontSize: 14,
                        )),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(emp.name, style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14, color: _textPrim,
                          ), maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Text(emp.role, style: const TextStyle(
                            fontSize: 11, color: _textSec,
                          ), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      )),

                      // Status dot
                      Container(
                        width: 8, height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: emp.isActive ? _green : _red,
                        ),
                      ),
                    ]),

                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 10),

                    // Dept badge + ID
                    Row(children: [
                      _Badge(label: emp.department, color: deptC),
                      const SizedBox(width: 6),
                      Text(emp.id, style: const TextStyle(fontSize: 11, color: _textSec)),
                      const Spacer(),
                      // Delete icon
                      GestureDetector(
                        onTap: widget.onDelete,
                        child: const Icon(Icons.delete_outline, size: 16, color: _textSec),
                      ),
                    ]),

                    const SizedBox(height: 6),
                    Row(children: [
                      const Icon(Icons.mail_outline, size: 12, color: _textSec),
                      const SizedBox(width: 4),
                      Expanded(child: Text(emp.email, style: const TextStyle(
                        fontSize: 11, color: _textSec,
                      ), overflow: TextOverflow.ellipsis)),
                    ]),
                  ],
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color  color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(label, style: TextStyle(
      color: color, fontSize: 10, fontWeight: FontWeight.w700,
    )),
  );
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final String query;
  const _EmptyState({required this.query});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.search_off_rounded, size: 64, color: _textSec),
      const SizedBox(height: 16),
      Text(
        query.isEmpty ? 'No employees found' : 'No results for "$query"',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _textPrim),
      ),
      const SizedBox(height: 6),
      const Text('Try adjusting your search or filters.',
          style: TextStyle(color: _textSec, fontSize: 13)),
    ]),
  );
}

// ── Employee detail dialog ────────────────────────────────────────────────────

class _EmployeeDetailDialog extends StatelessWidget {
  final Employee employee;
  const _EmployeeDetailDialog({required this.employee});

  @override
  Widget build(BuildContext context) {
    final deptC = _deptColor(employee.department);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: 380,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Header
          Container(
            height: 80,
            decoration: BoxDecoration(
              color: deptC,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            alignment: Alignment.center,
            child: CircleAvatar(
              radius: 30,
              backgroundColor: Colors.white.withOpacity(0.25),
              child: Text(employee.avatarInitials, style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20,
              )),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Text(employee.name, style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800, color: _textPrim,
              ))),
              Center(child: Text(employee.role, style: const TextStyle(
                fontSize: 13, color: _textSec,
              ))),
              const SizedBox(height: 20),
              _DetailRow(icon: Icons.badge_outlined,       label: 'Employee ID',  value: employee.id),
              _DetailRow(icon: Icons.business_outlined,    label: 'Department',   value: employee.department),
              _DetailRow(icon: Icons.mail_outline,         label: 'Email',        value: employee.email),
              _DetailRow(icon: Icons.calendar_today,       label: 'Joined',       value: employee.joinDate),
              _DetailRow(
                icon:  Icons.circle,
                label: 'Status',
                value: employee.isActive ? 'Active' : 'Inactive',
                valueColor: employee.isActive ? _green : _red,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    backgroundColor: _navy.withOpacity(0.06),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Close', style: TextStyle(color: _navy, fontWeight: FontWeight.w700)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String   label;
  final String   value;
  final Color?   valueColor;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(children: [
      Icon(icon, size: 16, color: _textSec),
      const SizedBox(width: 10),
      Text(label, style: const TextStyle(color: _textSec, fontSize: 13, )),
      const Spacer(),
      Text(value, style: TextStyle(
        color: valueColor ?? _textPrim,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      )),
    ]),
  );
}

// ── Entry point (optional, for standalone testing) ───────────────────────────

