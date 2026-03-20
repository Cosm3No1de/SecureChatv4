import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D021A), // Darker admin theme
        appBar: AppBar(
          title: Text("COSM3 COMMAND CENTER", style: GoogleFonts.shareTechMono(color: const Color(0xFFAA00FF))),
          backgroundColor: Colors.black,
          centerTitle: true,
          elevation: 5,
          shadowColor: const Color(0xFFAA00FF).withValues(alpha: 0.5),
          bottom: TabBar(
            indicatorColor: const Color(0xFFAA00FF),
            labelColor: const Color(0xFFAA00FF),
            unselectedLabelColor: Colors.white54,
            tabs: const [
              Tab(icon: Icon(Icons.security), text: "AMENAZAS"),
              Tab(icon: Icon(Icons.radar), text: "MAPA DE SALAS"),
              Tab(icon: Icon(Icons.people_alt_outlined), text: "AGENTES"),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _ThreatsTab(),
            _RoomsTab(),
            _AgentsTab(),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------
// TAB 1: AMENAZAS (Security Alerts)
// ----------------------------------------------------
class _ThreatsTab extends StatelessWidget {
  const _ThreatsTab();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "REGISTRO DE INCIDENCIAS CRÍTICAS",
            style: GoogleFonts.shareTechMono(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('security_alerts')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: const Color(0xFFAA00FF)));
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text("SISTEMA 100% SEGURO. SIN AMENAZAS.", style: GoogleFonts.shareTechMono(color: Colors.greenAccent, fontSize: 18)));
                }
                final docs = snapshot.data!.docs;
                return Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.redAccent.withValues(alpha: 0.2)),
                    color: Colors.black45,
                  ),
                  child: ListView.separated(
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const Divider(color: Colors.white12),
                    itemBuilder: (context, index) {
                      final alert = docs[index].data() as Map<String, dynamic>;
                      final eventType = alert['event_type'] ?? 'Desconocido';
                      final description = alert['description'] ?? '';
                      final device = alert['device_type'] ?? 'Desconocido';
                      String timeString = "En proceso...";
                      if (alert['timestamp'] != null) {
                        final dt = (alert['timestamp'] as Timestamp).toDate();
                        timeString = DateFormat('yyyy-MM-dd HH:mm:ss').format(dt);
                      }
                      final bool isSevere = eventType.toString().contains('Root') || eventType.toString().contains('AppCheck');
                      return ListTile(
                        leading: Icon(
                          isSevere ? Icons.warning_amber_rounded : Icons.security,
                          color: isSevere ? Colors.redAccent : Colors.orangeAccent,
                          size: 30,
                        ),
                        title: Text("AMENAZA: $eventType", style: GoogleFonts.shareTechMono(color: isSevere ? Colors.redAccent : Colors.orangeAccent, fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("DETALLE: $description", style: const TextStyle(color: Colors.white70)),
                            Text("DISPOSITIVO: $device", style: const TextStyle(color: Colors.white38)),
                          ],
                        ),
                        trailing: Text(timeString, style: GoogleFonts.shareTechMono(color: const Color(0xFFAA00FF), fontSize: 12)),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------
// TAB 2: MAPA DE SALAS (Lobbies)
// ----------------------------------------------------
class _RoomsTab extends StatelessWidget {
  const _RoomsTab();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "SALAS DE CHAT DETECTADAS (CANALES AES)",
            style: GoogleFonts.shareTechMono(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('channels').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: const Color(0xFFAA00FF)));
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text("NO HAY SALAS ACTIVAS", style: GoogleFonts.shareTechMono(color: Colors.white54, fontSize: 16)));
                }
                final docs = snapshot.data!.docs;
                return Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFAA00FF).withValues(alpha: 0.3)),
                    color: Colors.black45,
                  ),
                  child: ListView.separated(
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const Divider(color: Colors.white12),
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      // Dependiendo de lo que guardes en 'channels'
                      final Map<String, dynamic> data = (doc.data() as Map<String, dynamic>?) ?? {};
                      final host = data['hostNickname'] ?? 'Host Desconocido';
                      final channelState = data['isLocked'] == true ? 'CERRADA / BLOQUEADA 🔒' : 'ABIERTA 🟢';
                      
                      return ListTile(
                        leading: const Icon(Icons.satellite_alt, color: const Color(0xFFAA00FF), size: 30),
                        title: Text("CÓDIGO SALA: ${doc.id}", style: GoogleFonts.shareTechMono(color: Colors.white, fontWeight: FontWeight.bold)),
                        subtitle: Text("Host Original: $host\nEstado: $channelState", style: const TextStyle(color: Colors.white54)),
                        trailing: ElevatedButton(
                          onPressed: () {}, // Delete or Drop Channel feature could go here
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, side: const BorderSide(color: Colors.redAccent)),
                          child: const Text("AUDITAR", style: TextStyle(color: Colors.redAccent, fontSize: 10)),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------
// TAB 3: AGENTES ONLINE (Usuarios)
// ----------------------------------------------------
class _AgentsTab extends StatelessWidget {
  const _AgentsTab();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "RADAR DE OPERADORES GLOBALES",
            style: GoogleFonts.shareTechMono(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('connected_users')
                  .orderBy('last_seen', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: const Color(0xFFAA00FF)));
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text("NO HAY RED DE AGENTES DETECTADA", style: GoogleFonts.shareTechMono(color: Colors.white54, fontSize: 16)));
                }
                final docs = snapshot.data!.docs;
                return Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.3)),
                    color: Colors.black45,
                  ),
                  child: ListView.separated(
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const Divider(color: Colors.white12),
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data = doc.data() as Map<String, dynamic>;
                      final status = data['status'] ?? 'UNKNOWN';
                      String timeString = "Recientemente";
                      if (data['last_seen'] != null) {
                        final dt = (data['last_seen'] as Timestamp).toDate();
                        timeString = "${dt.hour}:${dt.minute.toString().padLeft(2, '0')} (${dt.day}/${dt.month})";
                      }
                      
                      return ListTile(
                        leading: const Icon(Icons.person_pin, color: Colors.greenAccent, size: 30),
                        title: Text("ALIAS: ${doc.id}", style: GoogleFonts.shareTechMono(color: Colors.greenAccent, fontSize: 18, fontWeight: FontWeight.bold)),
                        subtitle: Text("Última Señal: $timeString", style: const TextStyle(color: Colors.white54)),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: Colors.greenAccent.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)),
                          child: Text(status, style: GoogleFonts.shareTechMono(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
