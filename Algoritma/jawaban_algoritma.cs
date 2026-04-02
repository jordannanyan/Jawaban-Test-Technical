// ============================================================
// JAWABAN TEST ALGORITMA - PT ARTHA INFOTAMA
// Language: C#
// ============================================================

using System;
using System.Globalization;

class JawabanAlgoritma
{
    static void Main(string[] args)
    {
        // Uncomment salah satu untuk menjalankan:
        // SoalA();
        // SoalB();
        // SoalC();
        // SoalD();
    }


    // ============================================================
    // SOAL A — Bilangan Emirp
    // Emirp: bilangan prima yang jika digitnya dibalik
    //        menghasilkan bilangan prima berbeda.
    // Input : angka positif N, 1 < N < 1.000.000
    // Output: apakah N bukan prima / prima / emirp
    // ============================================================
    static void SoalA()
    {
        Console.Write("Masukkan angka N: ");
        int N = int.Parse(Console.ReadLine());
        int R = ReverseNumber(N);

        if (!IsPrime(N))
        {
            Console.WriteLine($"{N} bukan bilangan prima.");
        }
        else if (R != N && IsPrime(R))
        {
            // Prima, baliknya juga prima, dan bukan palindrom
            Console.WriteLine($"{N} merupakan bilangan emirp.");
        }
        else
        {
            // Prima biasa (baliknya bukan prima, atau palindrom seperti 11)
            Console.WriteLine($"{N} merupakan bilangan prima.");
        }
    }

    // Helper A: cek apakah n adalah bilangan prima
    static bool IsPrime(int n)
    {
        if (n < 2) return false;
        if (n == 2) return true;
        if (n % 2 == 0) return false;

        // Cukup cek pembagi sampai akar n
        for (int i = 3; i <= Math.Sqrt(n); i += 2)
        {
            if (n % i == 0) return false;
        }
        return true;
    }

    // Helper A: balik digit angka (misal 17 -> 71)
    static int ReverseNumber(int n)
    {
        int result = 0;
        while (n > 0)
        {
            result = result * 10 + (n % 10);
            n /= 10;
        }
        return result;
    }


    // ============================================================
    // SOAL B — Tukar Dua Bilangan dengan Hanya 2 Variabel
    // Tanpa variabel ketiga (temp).
    // Menggunakan trik aritmatika: A+B, A-B
    // ============================================================
    static void SoalB()
    {
        Console.Write("Masukkan A: ");
        int A = int.Parse(Console.ReadLine());

        Console.Write("Masukkan B: ");
        int B = int.Parse(Console.ReadLine());

        Console.WriteLine($"Sebelum : A={A}, B={B}");

        // Langkah penukaran tanpa variabel ketiga
        A = A + B;  // A sekarang menyimpan jumlah keduanya
        B = A - B;  // B = jumlah - B_lama = A_lama
        A = A - B;  // A = jumlah - A_lama = B_lama

        Console.WriteLine($"Sesudah : A={A}, B={B}");
    }


    // ============================================================
    // SOAL C — Cek Isi String: Huruf / Angka / Keduanya
    // ============================================================
    static void SoalC()
    {
        Console.Write("Masukkan string: ");
        string s = Console.ReadLine();

        if (string.IsNullOrEmpty(s))
        {
            Console.WriteLine("Input tidak boleh kosong.");
            return;
        }

        bool hasLetter = false;
        bool hasDigit  = false;

        foreach (char c in s)
        {
            if (char.IsLetter(c)) hasLetter = true;
            if (char.IsDigit(c))  hasDigit  = true;
        }

        if (hasLetter && hasDigit)
            Console.WriteLine("Huruf dan angka");
        else if (hasLetter)
            Console.WriteLine("Huruf saja");
        else if (hasDigit)
            Console.WriteLine("Angka saja");
        else
            Console.WriteLine("Input tidak mengandung huruf maupun angka");
    }


    // ============================================================
    // SOAL D — Cek Angka di Belakang Koma (Regional Setting Apapun)
    // Tidak boleh hardcode '.' atau ',' karena berbeda tiap region.
    // Solusi: gunakan CultureInfo.CurrentCulture dari OS.
    // ============================================================
    static void SoalD()
    {
        Console.Write("Masukkan angka: ");
        string input = Console.ReadLine();

        // Parse menggunakan culture dari regional setting OS saat ini.
        // Di Indonesia defaultnya koma (,), di US/UK titik (.).
        // Dengan cara ini, kode berjalan benar di regional apapun.
        bool parsed = decimal.TryParse(
            input,
            NumberStyles.Any,
            CultureInfo.CurrentCulture,
            out decimal number
        );

        // Fallback: jika gagal parse dengan culture lokal,
        // coba dengan InvariantCulture (titik sebagai desimal)
        if (!parsed)
        {
            parsed = decimal.TryParse(
                input,
                NumberStyles.Any,
                CultureInfo.InvariantCulture,
                out number
            );
        }

        if (!parsed)
        {
            Console.WriteLine("Input bukan angka yang valid.");
            return;
        }

        // Bandingkan nilai asli dengan nilai setelah dibulatkan ke bawah
        if (number != Math.Floor(number))
            Console.WriteLine("Mengandung angka koma");
        else
            Console.WriteLine("Tidak mengandung koma");
    }
}
