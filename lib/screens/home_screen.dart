import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../services/bluetooth_service.dart';
import '../services/print_queue_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  double _brightness = 0.0;
  double _contrast = 1.2;
  bool _autoCrop = true;
  bool _autoCut = true;

  Future<void> _pickPdfFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: true,
    );

    if (result != null && result.files.isNotEmpty) {
      final queue = context.read<PrintQueueService>();
      final newItems = result.files
          .where((f) => f.path != null)
          .map((f) => PrintJobItem(fileName: f.name, filePath: f.path!))
          .toList();
      queue.addFiles(newItems);
    }
  }

  Color _statusColor(PrintStatus status) {
    switch (status) {
      case PrintStatus.menunggu:
        return Colors.grey;
      case PrintStatus.memproses:
        return Colors.orange;
      case PrintStatus.mencetak:
        return Colors.blue;
      case PrintStatus.selesai:
        return Colors.green;
      case PrintStatus.gagal:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.watch<BluetoothService>();
    final queue = context.watch<PrintQueueService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thermal PDF 80mm'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Bagian Bluetooth
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Printer Bluetooth',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      TextButton.icon(
                        onPressed: bt.isScanning ? null : () => bt.loadPairedDevices(),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Scan'),
                      ),
                    ],
                  ),
                  if (bt.pairedDevices.isNotEmpty)
                    DropdownButton<dynamic>(
                      isExpanded: true,
                      hint: const Text('Pilih printer thermal paired'),
                      value: bt.selectedDevice,
                      items: bt.pairedDevices.map((d) {
                        return DropdownMenuItem(
                          value: d,
                          child: Text('${d.name} (${d.macAdress})'),
                        );
                      }).toList(),
                      onChanged: (d) {
                        if (d != null) bt.connect(d);
                      },
                    )
                  else
                    const Text('Tekan Scan untuk menampilkan printer yang sudah dipasangkan.'),
                  const SizedBox(height: 8),
                  Text(
                    bt.isConnected ? 'Status: Terhubung' : 'Status: Belum terhubung',
                    style: TextStyle(
                      color: bt.isConnected ? Colors.green : Colors.red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Pengaturan Cetak
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pengaturan Kertas & Gambar (80mm)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Auto-Crop margin putih'),
                    value: _autoCrop,
                    onChanged: (v) => setState(() => _autoCrop = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Auto-Cut setelah cetak'),
                    value: _autoCut,
                    onChanged: (v) => setState(() => _autoCut = v),
                  ),
                  Text('Brightness: ${_brightness.toInt()}'),
                  Slider(
                    value: _brightness,
                    min: -50,
                    max: 50,
                    onChanged: (v) => setState(() => _brightness = v),
                  ),
                  Text('Kontras: ${_contrast.toStringAsFixed(1)}'),
                  Slider(
                    value: _contrast,
                    min: 0.5,
                    max: 2.5,
                    onChanged: (v) => setState(() => _contrast = v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Tombol Pilih & Cetak
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: queue.isPrinting ? null : _pickPdfFiles,
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('Pilih PDF Resi'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: queue.isPrinting ? null : () => queue.clearQueue(),
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Hapus antrean',
              ),
            ],
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: (!bt.isConnected || queue.items.isEmpty || queue.isPrinting)
                ? null
                : () => queue.startQueue(
                      bluetooth: bt,
                      brightness: _brightness,
                      contrast: _contrast,
                      autoCrop: _autoCrop,
                      autoCut: _autoCut,
                    ),
            icon: const Icon(Icons.print),
            label: Text(queue.isPrinting ? 'Sedang Mencetak...' : 'Mulai Antrean Cetak'),
          ),
          const SizedBox(height: 16),

          // Daftar Antrean
          const Text(
            'Antrean Cetak',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          if (queue.items.isEmpty)
            const Text('Belum ada file PDF di antrean.')
          else
            ...queue.items.map(
              (item) => ListTile(
                dense: true,
                leading: const Icon(Icons.description),
                title: Text(item.fileName),
                subtitle: item.errorMessage != null ? Text(item.errorMessage!) : null,
                trailing: Text(
                  item.status.name.toUpperCase(),
                  style: TextStyle(
                    color: _statusColor(item.status),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
