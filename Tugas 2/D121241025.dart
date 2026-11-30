// =====================================================
// Mini Practice - Dasar Pemrograman Dart
// Program kasir sederhana:
//   1. Menyimpan daftar harga
//   2. Menyimpan daftar belanjaan
//   3. Menentukan case diskon belanjaan
//   4. Menampilkan total akhir belanjaan
// =====================================================

// 1. Daftar harga (Map: nama barang -> harga satuan dalam Rupiah)
Map<String, int> daftarHarga = {
  'Beras 5kg': 65000,
  'Minyak Goreng': 18000,
  'Telur 1 rak': 28000,
  'Gula 1kg': 15000,
  'Kopi Sachet': 12000,
};

// 2. Daftar belanjaan (Map: nama barang -> jumlah yang dibeli)
Map<String, int> daftarBelanja = {
  'Beras 5kg': 1,
  'Minyak Goreng': 2,
  'Telur 1 rak': 1,
  'Kopi Sachet': 3,
};

// Function: menghitung subtotal semua belanjaan
int hitungSubtotal(Map<String, int> belanja, Map<String, int> harga) {
  int total = 0;
  for (var item in belanja.entries) {
    int hargaSatuan = harga[item.key] ?? 0; // 0 jika barang tidak ada di daftar harga
    total = total + (hargaSatuan * item.value);
  }
  return total;
}

// 3. Function: menentukan persen diskon berdasarkan subtotal
double tentukanDiskon(int subtotal) {
  if (subtotal >= 200000) {
    return 0.15; // diskon 15%
  } else if (subtotal >= 100000) {
    return 0.10; // diskon 10%
  } else if (subtotal >= 50000) {
    return 0.05; // diskon 5%
  } else {
    return 0.0; // tidak ada diskon
  }
}

// Function: menampilkan rincian setiap barang
void tampilkanRincian(Map<String, int> belanja, Map<String, int> harga) {
  for (var item in belanja.entries) {
    int hargaSatuan = harga[item.key] ?? 0;
    int jumlahHarga = hargaSatuan * item.value;
    print('${item.key} x${item.value} @Rp$hargaSatuan = Rp$jumlahHarga');
  }
}

void main() {
  print('========== STRUK BELANJA ==========');
  tampilkanRincian(daftarBelanja, daftarHarga);
  print('-----------------------------------');

  int subtotal = hitungSubtotal(daftarBelanja, daftarHarga);
  double persenDiskon = tentukanDiskon(subtotal);
  int potongan = (subtotal * persenDiskon).round();
  int totalAkhir = subtotal - potongan;
  bool dapatDiskon = persenDiskon > 0;

  print('Subtotal      : Rp$subtotal');

  // 4. Menampilkan total akhir
  if (dapatDiskon) {
    print('Diskon ${(persenDiskon * 100).toInt()}%    : -Rp$potongan');
  } else {
    print('Diskon        : tidak ada (belanja < Rp50000)');
  }
  print('Total Akhir   : Rp$totalAkhir');
  print('===================================');
}
