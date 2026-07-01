# Bufor importu płac w Microsoft Business Central – AL Language

**Autor:** [imię i nazwisko]  
**Rok utworzenia:** 2026

> **Uwaga wstępna:** Tutorial opracowano dla Microsoft Business Central w wersji 24.x lub nowszej z użyciem języka AL. Kod tworzony jest na macOS za pomocą Visual Studio Code; wdrożenie odbywa się na zdalnym serwerze Windows z zainstalowanym BC. Numery obiektów AL użyte w tutorialu (50100–50103) należy dostosować do puli numerów przyznanej w projekcie. Format pliku importu ustalono na podstawie rzeczywistego pliku eksportu z Symfonia ERP Kadry i Płace 22.x.
>
> **Efekt końcowy:** Rozszerzenie BC zawierające tabelę buforową, stronę do podglądu zaimportowanych wierszy z akcjami importu i tworzenia wierszy dziennika, XMLport wczytujący własny format blokowy pliku Symfonii oraz codeunit przetwarzający bufor na wiersze dziennika głównego.

---

## Spis treści

1. [Wprowadzenie](#1-wprowadzenie)
2. [Słownik pojęć](#2-słownik-pojęć)
3. [Plan działania](#3-plan-działania)
4. [Wymagania wstępne](#4-wymagania-wstępne)
5. [Inicjalizacja projektu AL](#5-inicjalizacja-projektu-al)
6. [Tworzenie tabeli bufora importu płac](#6-tworzenie-tabeli-bufora-importu-płac)
7. [Tworzenie strony bufora importu płac](#7-tworzenie-strony-bufora-importu-płac)
8. [Tworzenie XMLportu importu](#8-tworzenie-xmlportu-importu)
9. [Tworzenie codeunitu przetwarzania](#9-tworzenie-codeunitu-przetwarzania)
10. [Publikacja i testowanie rozszerzenia](#10-publikacja-i-testowanie-rozszerzenia)
11. [Podsumowanie](#11-podsumowanie)

---

## 1. Wprowadzenie

### Cel projektu

Niniejszy tutorial opisuje implementację podpunktu **3.1 – Bufor importu płac** w ramach projektu „Import płac z systemu Symfonia do Microsoft Business Central". Zadaniem jest stworzenie mechanizmu wczytującego plik eksportu naliczonych płac z Symfonii, przechowującego dane w tabeli buforowej w BC, a następnie umożliwiającego przeniesienie ich do dziennika głównego.

### Co zostanie zbudowane

1. **Tabela buforowa** (`Sal. Import Buffer`) — tabela tymczasowego przechowywania danych z pliku Symfonii przed ich przetworzeniem.
2. **Strona buforowa** (`Sal. Import Buffer`) — widok listowy umożliwiający przeglądanie zawartości bufora oraz uruchamianie akcji: importu z pliku i tworzenia wierszy dziennika.
3. **XMLport** (`Sal. Import XMLPort`) — obiekt wczytujący dane z pliku tekstowego wyeksportowanego z Symfonii i zapisujący je do tabeli bufora.
4. **Codeunit** (`Sal. Import Mgt.`) — jednostka kodu zawierająca logikę przetwarzania bufora na wiersze dziennika głównego BC.

### Zakres merytoryczny tutoriala

1. Konfiguracja środowiska deweloperskiego AL na macOS (VS Code + rozszerzenie AL Language).
2. Inicjalizacja projektu AL i połączenie z serwerem BC.
3. Definiowanie obiektów AL: Table, Page, XMLport, Codeunit.
4. Parsowanie własnego formatu blokowego pliku Symfonii przy użyciu maszyny stanów w XMLporcie.
5. Obsługa polskich znaków podczas importu pliku tekstowego.
6. Podstawy pracy z tabelą `Gen. Journal Line` (wiersze dziennika głównego BC).

### Szacowany czas wykonania

Około 3–4 godzin przy pierwszym kontakcie z językiem AL i środowiskiem BC.

---

## 2. Słownik pojęć

| Pojęcie | Znaczenie |
|---|---|
| **AL Language** | Język programowania aplikacji dla platformy Microsoft Business Central, następca języka C/AL. Pliki mają rozszerzenie `.al`. |
| **Rozszerzenie (Extension)** | Paczka kodu AL wdrażana do BC bez modyfikowania kodu bazowego systemu. Odpowiednik „modułu" lub „pluginu". |
| **XMLport** | Obiekt AL służący do importu lub eksportu danych; obsługuje zarówno format XML, jak i pliki tekstowe (CSV, własne formaty). Mimo nazwy nie jest ograniczony do XML. |
| **VariableText** | Tryb pracy XMLportu dla plików tekstowych ze zmienną długością pól, rozdzielonych separatorem (np. `;`, `,`, `=`). |
| **Maszyna stanów** | Technika programistyczna, w której kod śledzi bieżący „stan" przetwarzania (np. „jestem wewnątrz bloku Zapis") i na tej podstawie podejmuje różne działania dla tej samej linii wejściowej. |
| **Tabela buforowa** | Tabela pomocnicza przechowująca dane tymczasowo — przed ich walidacją i przeniesieniem do tabel docelowych systemu. |
| **Dziennik główny (Gen. Journal)** | Mechanizm BC do wprowadzania zapisów księgowych przed ich ostatecznym zaksięgowaniem (posting). |
| **Szablon dziennika (Journal Template)** | Konfiguracja nadrzędna dziennika głównego w BC, określająca typ dziennika (np. PK — przeksięgowania). |
| **Instancja dziennika (Journal Batch)** | Konkretna partia wierszy w ramach szablonu; umożliwia rozdzielenie pracy wielu użytkowników lub rodzajów operacji. |
| **WN / MA** | Polska terminologia księgowa: WN = Winien (Debit) — zwiększenie aktywów lub zmniejszenie pasywów; MA = Ma (Credit) — odwrotnie. |
| **AutoSave** | Właściwość elementu tablicowego XMLportu; gdy ustawiona na `false`, rekord nie jest automatycznie zapisywany po każdym odczytanym wierszu — zapis odbywa się ręcznie w kodzie triggera. |

---

## 3. Plan działania

1. Zainstalować VS Code oraz rozszerzenie AL Language na macOS.
2. Utworzyć strukturę katalogów projektu AL i plik `app.json`.
3. Skonfigurować plik `launch.json` z danymi połączenia do zdalnego serwera BC.
4. Pobrać symbole ze zdalnego serwera BC (Download Symbols).
5. Przeanalizować strukturę pliku eksportu Symfonii i zaplanować schemat XMLportu.
6. Utworzyć plik tabeli bufora `Tab50100.SalImportBuffer.al` z polami odpowiadającymi danym z pliku Symfonii.
7. Skompilować i opublikować tabelę na serwer BC (pierwsza weryfikacja połączenia).
8. Utworzyć plik strony `Pag50100.SalImportBuffer.al` z kolumnami i akcjami.
9. Utworzyć plik XMLportu `Xml50100.SalImportXMLPort.al` z trybem VariableText i maszyną stanów parsującą bloki Symfonii.
10. Utworzyć plik codeunitu `Cod50100.SalImportMgt.al` z procedurą tworzenia wierszy dziennika.
11. Skompilować i opublikować kompletne rozszerzenie na serwer BC.
12. Otworzyć stronę bufora w BC i przeprowadzić testowy import rzeczywistego pliku Symfonii.
13. Zweryfikować poprawność polskich znaków i wartości liczbowych w buforze.
14. Uruchomić akcję tworzenia wierszy dziennika i sprawdzić wynik w dzienniku głównym PK.

---

## 4. Wymagania wstępne

### Środowisko

| Element | Wymagana wersja / uwaga |
|---|---|
| macOS | Dowolna wspierana wersja (Ventura lub nowsza zalecana) |
| Visual Studio Code | 1.85 lub nowszy |
| Rozszerzenie AL Language | 12.x lub nowszy (instalacja z VS Code Marketplace) |
| Microsoft Business Central | 24.x lub nowszy, dostęp przez zdalny pulpit (Windows) |
| Dostęp do serwera BC | Adres URL w formacie `http://hostname:port/instancename`, dane logowania, uprawnienia dewelopera |
| Numer puli obiektów AL | Zakres 50000–99999 jest typowo używany w środowiskach deweloperskich; tutorial używa 50100–50103 |

### Wiedza wstępna

- Podstawowa znajomość VS Code (otwieranie plików, terminal, paleta poleceń `Cmd+Shift+P`).
- Podstawy programowania obiektowego (pojęcie klasy/funkcji).
- Znajomość pojęcia tabeli relacyjnej (kolumny, klucz główny).
- Ogólna wiedza o procesie księgowania (dokument → dziennik → zaksięgowanie).

---

## 5. Inicjalizacja projektu AL

### Krok 5.1 Instalacja rozszerzenia AL Language

#### Cel kroku

Zainstalować rozszerzenie AL Language w VS Code, które dostarcza kolorowanie składni, autouzupełnianie i możliwość wdrożenia kodu na serwer BC.

#### Co należy zrobić

1. Otworzyć VS Code.
2. Przejść do widoku rozszerzeń (`Cmd+Shift+X`).
3. Wyszukać `AL Language` i zainstalować rozszerzenie od Microsoft (identyfikator: `ms-dynamics-smb.al`).
4. Poczekać na zakończenie instalacji i przeładować VS Code jeśli zostanie wyświetlony taki komunikat.

#### Kod / polecenia

Brak poleceń terminalowych — instalacja przez interfejs graficzny VS Code.

#### Wyjaśnienie

Rozszerzenie [AL Language](https://marketplace.visualstudio.com/items?itemName=ms-dynamics-smb.al) jest oficjalnym narzędziem Microsoftu do tworzenia rozszerzeń BC. Bez niego VS Code nie rozpoznaje składni `.al` i nie posiada możliwości wdrożenia kodu na serwer.

#### Sprawdzenie

Po instalacji wpisanie w palecie poleceń (`Cmd+Shift+P`) frazy `AL:` powinno wyświetlić listę dostępnych komend AL.

#### Efekt

VS Code jest gotowy do pracy z kodem AL.

#### Typowe problemy

1. Rozszerzenie nie pojawia się po wyszukaniu — należy upewnić się, że korzysta się z oryginalnego VS Code (nie Codium ani innego forka).
2. Po instalacji rozszerzenie jest nieaktywne — należy przeładować okno (`Cmd+Shift+P` → „Reload Window").

---

### Krok 5.2 Tworzenie struktury projektu AL

#### Cel kroku

Utworzyć katalog projektu o właściwej strukturze folderów i wygenerować startowy plik `app.json`.

#### Co należy zrobić

1. Utworzyć nowy folder projektu, np. `SalaryImportExtension`.
2. Otworzyć ten folder w VS Code (`File → Open Folder`).
3. Uruchomić komendę `AL: Go! (New Project)` z palety poleceń i wybrać wersję BC (np. `5.0` dla BC 24.x).
4. Ręcznie utworzyć podkatalogi `src/table`, `src/page`, `src/xmlport`, `src/codeunit`.

#### Kod / polecenia

```text
SalaryImportExtension/
├── app.json
├── .vscode/
│   └── launch.json
└── src/
    ├── table/
    ├── page/
    ├── xmlport/
    └── codeunit/
```

Zawartość wygenerowanego `app.json` po korekcie zakresu numerów:

```json
{
  "id": "<unikalny-guid>",
  "name": "SalaryImportExtension",
  "publisher": "<NazwaPublikującego>",
  "version": "1.0.0.0",
  "platform": "24.0.0.0",
  "application": "24.0.0.0",
  "idRanges": [
    { "from": 50100, "to": 50110 }
  ],
  "runtime": "13.0"
}
```

#### Wyjaśnienie

Podkatalogi w `src/` nie są wymagane technicznie, lecz ułatwiają orientację — każdy typ obiektu AL ma swój folder. Pole `"idRanges"` określa numery, których rozszerzenie może używać dla własnych obiektów.

#### Sprawdzenie

Plik `app.json` pojawia się w folderze projektu.

#### Efekt

Projekt AL ma poprawną strukturę i plik manifestu gotowy do edycji.

#### Typowe problemy

1. Komenda `AL: Go!` nie pojawia się — rozszerzenie AL Language nie zostało zainstalowane lub nie przeładowano okna.
2. W `app.json` pole `"idRanges"` zawiera inne wartości — należy ręcznie zmienić zakres na `50100–50110`.

---

### Krok 5.3 Konfiguracja połączenia z serwerem BC

#### Cel kroku

Uzupełnić plik `launch.json` o dane zdalnego serwera BC i pobrać symbole.

#### Co należy zrobić

1. Otworzyć plik `.vscode/launch.json`.
2. Uzupełnić pola `server` i `serverInstance`.
3. Uruchomić `AL: Download Symbols` z palety poleceń.

#### Kod / polecenia

```json
{
  "version": "0.2.0",
  "configurations": [
    {
      "type": "al",
      "request": "launch",
      "name": "Zdalny serwer BC",
      "server": "http://<adres-serwera>",
      "serverInstance": "<nazwa-instancji>",
      "authentication": "UserPassword",
      "startupObjectType": "Page",
      "startupObjectId": 50100,
      "breakOnError": "All",
      "launchBrowser": true
    }
  ]
}
```

#### Wyjaśnienie

`"startupObjectId": 50100` — po wdrożeniu BC automatycznie otworzy stronę bufora, co przyspiesza testowanie. `"authentication": "UserPassword"` — VS Code zapyta o login i hasło przy każdym wdrożeniu.

> ⚠️ **Bezpieczeństwo:** Nie wpisywać hasła bezpośrednio w pliku `launch.json`. VS Code przechowuje poświadczenia w systemowym menedżerze kluczy.

#### Sprawdzenie

Po `AL: Download Symbols` w folderze `.alpackages/` powinny pojawić się pliki `.app` z symbolami BC.

#### Efekt

VS Code jest połączony z serwerem BC i posiada symbole potrzebne do autouzupełniania kodu.

#### Typowe problemy

1. Błąd `Could not download symbols` — błędny adres serwera lub brak uprawnień dewelopera na koncie BC.
2. Błąd certyfikatu SSL — przejść na połączenie HTTP na środowisku deweloperskim.

---

## 6. Tworzenie tabeli bufora importu płac

Tabela bufora przechowuje wiersze wczytane z pliku Symfonii przed przeniesieniem do dziennika głównego. Każdy rekord odpowiada jednemu blokowi `Zapis{}` z pliku.

### Krok 6.1 Definicja obiektu tabeli i pole klucza głównego

#### Cel kroku

Utworzyć plik `.al` z podstawowym szkieletem obiektu `table` i polem klucza głównego z automatyczną inkrementacją.

#### Co należy zrobić

1. W katalogu `src/table/` utworzyć nowy plik `Tab50100.SalImportBuffer.al`.
2. Wpisać deklarację obiektu tabeli z polem `Entry No.`.

#### Kod / polecenia

```al
// Plik: src/table/Tab50100.SalImportBuffer.al
table 50100 "Sal. Import Buffer"
{
    Caption = 'Bufor importu płac';
    DataClassification = CustomerContent;

    fields
    {
        // Klucz główny — AutoIncrement nadaje kolejne wartości przy każdym Insert
        field(1; "Entry No."; Integer)
        {
            Caption = 'Nr pozycji';
            AutoIncrement = true;
            DataClassification = SystemMetadata;
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
    }
}
```

#### Wyjaśnienie

`AutoIncrement = true` jest dozwolone wyłącznie dla pola klucza głównego. `Clustered = true` oznacza, że dane są fizycznie posortowane według tego klucza, co przyspiesza sekwencyjne odczyty.

#### Sprawdzenie

Nacisnąć `Ctrl+F5`. W oknie Output pojawia się `Extension published successfully`.

#### Efekt

Na serwerze BC istnieje pusta tabela z jednym polem.

#### Typowe problemy

1. `Object number 50100 is not within the allowed range` — numer spoza zakresu w `app.json`; zmienić zakres.
2. `AutoIncrement cannot be used` — właściwość użyta na polu niebędącym kluczem głównym.

---

### Krok 6.2 Dodanie pól nagłówkowych i wierszy

#### Cel kroku

Dodać pozostałe pola tabeli odpowiadające danym z bloków `Dokument{}` i `Zapis{}` pliku Symfonii.

#### Co należy zrobić

1. Dopisać sześć pól do bloku `fields`.
2. Dodać klucz pomocniczy na polu `Document No.`.

#### Kod / polecenia

```al
        // Z nagłówka Dokument{}: pole "Nazwa" — numer dokumentu płacowego
        field(2; "Document No."; Code[20])
        {
            Caption = 'Nr dokumentu';
            DataClassification = CustomerContent;
        }
        // Z nagłówka Dokument{}: pole "DataOper" — data operacji w formacie rrrr-MM-dd
        field(3; "Posting Date"; Date)
        {
            Caption = 'Data księgowania';
            DataClassification = CustomerContent;
        }
        // Z bloku Zapis{}: pole "WN/MA" — kierunek księgowania
        field(4; "Debit Credit"; Option)
        {
            Caption = 'WN/MA';
            DataClassification = CustomerContent;
            OptionMembers = " ",WN,MA;
            OptionCaption = ' ,WN,MA';
        }
        // Z bloku Zapis{}: pole "Kwota" — kwota zapisu, zawsze dodatnia
        field(5; Amount; Decimal)
        {
            Caption = 'Kwota';
            DataClassification = CustomerContent;
        }
        // Z bloku Zapis{}: pole "Konto" — numer konta w Symfonii (może różnić się od konta w BC)
        field(6; "Account No."; Code[20])
        {
            Caption = 'Nr konta';
            DataClassification = CustomerContent;
        }
        // Z bloku Zapis{}: pole "Opis" — opis operacji
        field(7; Description; Text[100])
        {
            Caption = 'Opis';
            DataClassification = CustomerContent;
        }
```

Klucz pomocniczy — wewnątrz bloku `keys`:

```al
        // Klucz pomocniczy do filtrowania wierszy jednego dokumentu
        key(DocumentNo; "Document No.") { }
```

#### Wyjaśnienie

1. `Code[20]` — typ dla kodów i numerów; automatycznie konwertuje na wielkie litery, max. 20 znaków.
2. `Option` z `OptionMembers = " ",WN,MA` — wyliczenie z trzema wartościami: pusta (indeks 0), WN (indeks 1), MA (indeks 2). Indeks całkowitoliczbowy można przypisywać bezpośrednio do pola Option — jest to używane w XMLporcie.
3. Pole `Account No.` przechowuje numer konta **z Symfonii** — mapowanie na numery kont BC realizuje osobny moduł (punkt 2.2 specyfikacji).

> ⚠️ **Uwaga praktyczna:** Pole `Amount` jest zawsze dodatnie. Znak operacji (debet/kredyt) wynika wyłącznie z pola `Debit Credit`. Przy tworzeniu wierszy dziennika codeunit zamieni to na podpisaną kwotę wymaganą przez `Gen. Journal Line`.

#### Sprawdzenie

Skompilować projekt (`Ctrl+F5`). Brak błędów.

#### Efekt

Tabela bufora jest kompletna — zawiera wszystkie pola potrzebne do przechowania jednego bloku `Zapis{}`.

#### Typowe problemy

1. `Field number must be unique` — dwa pola mają ten sam numer porządkowy.
2. `The key fields must be in the table` — błąd pisowni nazwy pola w deklaracji klucza.

---

### Pełny kod pliku `Tab50100.SalImportBuffer.al`

```al
// Plik: src/table/Tab50100.SalImportBuffer.al
table 50100 "Sal. Import Buffer"
{
    Caption = 'Bufor importu płac';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Nr pozycji';
            AutoIncrement = true;
            DataClassification = SystemMetadata;
        }
        field(2; "Document No."; Code[20])
        {
            Caption = 'Nr dokumentu';
            DataClassification = CustomerContent;
        }
        field(3; "Posting Date"; Date)
        {
            Caption = 'Data księgowania';
            DataClassification = CustomerContent;
        }
        field(4; "Debit Credit"; Option)
        {
            Caption = 'WN/MA';
            DataClassification = CustomerContent;
            OptionMembers = " ",WN,MA;
            OptionCaption = ' ,WN,MA';
        }
        field(5; Amount; Decimal)
        {
            Caption = 'Kwota';
            DataClassification = CustomerContent;
        }
        field(6; "Account No."; Code[20])
        {
            Caption = 'Nr konta';
            DataClassification = CustomerContent;
        }
        field(7; Description; Text[100])
        {
            Caption = 'Opis';
            DataClassification = CustomerContent;
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(DocumentNo; "Document No.") { }
    }
}
```

---

## 7. Tworzenie strony bufora importu płac

### Krok 7.1 Definicja strony i układ kolumn

#### Cel kroku

Utworzyć stronę listową powiązaną z tabelą bufora i zdefiniować kolumny.

#### Co należy zrobić

1. W katalogu `src/page/` utworzyć plik `Pag50100.SalImportBuffer.al`.
2. Zdefiniować obiekt strony z layoutem.

#### Kod / polecenia

```al
// Plik: src/page/Pag50100.SalImportBuffer.al
page 50100 "Sal. Import Buffer"
{
    Caption = 'Bufor importu płac';
    PageType = List;
    SourceTable = "Sal. Import Buffer";
    UsageCategory = Lists;
    ApplicationArea = All;
    // Bufor jest tylko do odczytu; edycja odbywa się wyłącznie przez import
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(BufferLines)
            {
                field("Entry No."; Rec."Entry No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Numer kolejny pozycji w buforze.';
                }
                field("Document No."; Rec."Document No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Numer dokumentu z pola Nazwa w pliku Symfonii.';
                }
                field("Posting Date"; Rec."Posting Date")
                {
                    ApplicationArea = All;
                    ToolTip = 'Data operacji z pola DataOper w pliku Symfonii.';
                }
                field("Account No."; Rec."Account No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Numer konta z pola Konto w bloku Zapis pliku Symfonii.';
                }
                field("Debit Credit"; Rec."Debit Credit")
                {
                    ApplicationArea = All;
                    ToolTip = 'Kierunek księgowania: WN (Winien) lub MA (Ma).';
                }
                field(Amount; Rec.Amount)
                {
                    ApplicationArea = All;
                    ToolTip = 'Kwota z pola Kwota w bloku Zapis pliku Symfonii.';
                }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    ToolTip = 'Opis operacji z pola Opis w bloku Zapis pliku Symfonii.';
                }
            }
        }
    }
}
```

#### Wyjaśnienie

`UsageCategory = Lists` sprawia, że strona pojawia się w wynikach wbudowanej wyszukiwarki BC. `Editable = false` blokuje ręczną edycję — dane trafiają do bufora wyłącznie przez XMLport.

#### Sprawdzenie

Skompilować projekt. Brak błędów.

#### Efekt

Strona posiada układ z siedmioma kolumnami.

#### Typowe problemy

1. `ToolTip must be specified` — każde pole widoczne dla użytkownika wymaga właściwości `ToolTip`.
2. Strona nie pojawia się w wyszukiwarce — brak `UsageCategory` lub `ApplicationArea`.

---

### Krok 7.2 Dodanie akcji na stronie

#### Cel kroku

Dodać trzy akcje: **Importuj płace**, **Utwórz wiersze dziennika** i **Wyczyść bufor**.

#### Co należy zrobić

1. Po sekcji `layout` dodać sekcję `actions` z blokiem `area(Processing)`.

#### Kod / polecenia

```al
    actions
    {
        area(Processing)
        {
            action(ImportPayroll)
            {
                Caption = 'Importuj płace';
                Image = Import;
                ApplicationArea = All;
                ToolTip = 'Wczytuje plik eksportu z Symfonii do bufora importu płac.';

                trigger OnAction()
                var
                    SalImportXmlPort: XmlPort "Sal. Import XMLPort";
                    ImportStream: InStream;
                    FileName: Text;
                begin
                    // Dialog wyboru pliku; zwraca false gdy użytkownik kliknie Anuluj
                    if not UploadIntoStream(
                        'Wybierz plik eksportu Symfonii',
                        '',
                        'Pliki tekstowe (*.txt)|*.txt|Wszystkie pliki (*.*)|*.*',
                        FileName,
                        ImportStream)
                    then
                        exit;

                    SalImportXmlPort.SetSource(ImportStream);
                    SalImportXmlPort.Import();

                    Message('Import zakończony. Wiersze zostały zapisane w buforze.');
                    CurrPage.Update(false);
                end;
            }
            action(CreateJournalLines)
            {
                Caption = 'Utwórz wiersze dziennika';
                Image = PostDocument;
                ApplicationArea = All;
                ToolTip = 'Przetwarza bufor importu i tworzy wiersze w dzienniku głównym.';

                trigger OnAction()
                var
                    SalImportMgt: Codeunit "Sal. Import Mgt.";
                begin
                    SalImportMgt.CreateJournalLines();
                    CurrPage.Update(false);
                end;
            }
            action(ClearBuffer)
            {
                Caption = 'Wyczyść bufor';
                Image = Delete;
                ApplicationArea = All;
                ToolTip = 'Usuwa wszystkie wiersze z bufora importu płac.';

                trigger OnAction()
                var
                    SalImportBuffer: Record "Sal. Import Buffer";
                begin
                    // Potwierdzenie przed operacją nieodwracalną
                    if not Confirm('Czy na pewno wyczyścić bufor importu płac? Operacja jest nieodwracalna.') then
                        exit;

                    SalImportBuffer.DeleteAll(true);
                    CurrPage.Update(false);
                end;
            }
        }
    }
```

#### Wyjaśnienie

1. `UploadIntoStream` — systemowy dialog wyboru pliku zwracający dane jako `InStream`. Filtr `*.txt` pasuje do pliku eksportu Symfonii.
2. `SetSource(ImportStream)` + `Import()` — podpięcie strumienia bajtów do XMLportu i uruchomienie parsowania.
3. `DeleteAll(true)` — usuwa wszystkie rekordy; parametr `true` uruchamia triggery `OnDelete`.

> ⚠️ **Bezpieczeństwo:** Akcja `ClearBuffer` jest nieodwracalna. Okno `Confirm` zapobiega przypadkowemu wyczyszczeniu.

#### Sprawdzenie

Po opublikowaniu na stronie bufora w BC powinny być widoczne trzy przyciski w obszarze Processing.

#### Efekt

Strona bufora jest kompletna funkcjonalnie.

#### Typowe problemy

1. Akcja `Importuj płace` zwraca błąd `XmlPort 'Sal. Import XMLPort' does not exist` — XMLport nie został jeszcze skompilowany.
2. Przyciski nie są widoczne — brak `ApplicationArea = All` na akcji.

---

### Pełny kod pliku `Pag50100.SalImportBuffer.al`

```al
// Plik: src/page/Pag50100.SalImportBuffer.al
page 50100 "Sal. Import Buffer"
{
    Caption = 'Bufor importu płac';
    PageType = List;
    SourceTable = "Sal. Import Buffer";
    UsageCategory = Lists;
    ApplicationArea = All;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(BufferLines)
            {
                field("Entry No."; Rec."Entry No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Numer kolejny pozycji w buforze.';
                }
                field("Document No."; Rec."Document No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Numer dokumentu z pola Nazwa w pliku Symfonii.';
                }
                field("Posting Date"; Rec."Posting Date")
                {
                    ApplicationArea = All;
                    ToolTip = 'Data operacji z pola DataOper w pliku Symfonii.';
                }
                field("Account No."; Rec."Account No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Numer konta z pola Konto w bloku Zapis pliku Symfonii.';
                }
                field("Debit Credit"; Rec."Debit Credit")
                {
                    ApplicationArea = All;
                    ToolTip = 'Kierunek księgowania: WN (Winien) lub MA (Ma).';
                }
                field(Amount; Rec.Amount)
                {
                    ApplicationArea = All;
                    ToolTip = 'Kwota z pola Kwota w bloku Zapis pliku Symfonii.';
                }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    ToolTip = 'Opis operacji z pola Opis w bloku Zapis pliku Symfonii.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ImportPayroll)
            {
                Caption = 'Importuj płace';
                Image = Import;
                ApplicationArea = All;
                ToolTip = 'Wczytuje plik eksportu z Symfonii do bufora importu płac.';

                trigger OnAction()
                var
                    SalImportXmlPort: XmlPort "Sal. Import XMLPort";
                    ImportStream: InStream;
                    FileName: Text;
                begin
                    if not UploadIntoStream(
                        'Wybierz plik eksportu Symfonii',
                        '',
                        'Pliki tekstowe (*.txt)|*.txt|Wszystkie pliki (*.*)|*.*',
                        FileName,
                        ImportStream)
                    then
                        exit;

                    SalImportXmlPort.SetSource(ImportStream);
                    SalImportXmlPort.Import();

                    Message('Import zakończony. Wiersze zostały zapisane w buforze.');
                    CurrPage.Update(false);
                end;
            }
            action(CreateJournalLines)
            {
                Caption = 'Utwórz wiersze dziennika';
                Image = PostDocument;
                ApplicationArea = All;
                ToolTip = 'Przetwarza bufor importu i tworzy wiersze w dzienniku głównym.';

                trigger OnAction()
                var
                    SalImportMgt: Codeunit "Sal. Import Mgt.";
                begin
                    SalImportMgt.CreateJournalLines();
                    CurrPage.Update(false);
                end;
            }
            action(ClearBuffer)
            {
                Caption = 'Wyczyść bufor';
                Image = Delete;
                ApplicationArea = All;
                ToolTip = 'Usuwa wszystkie wiersze z bufora importu płac.';

                trigger OnAction()
                var
                    SalImportBuffer: Record "Sal. Import Buffer";
                begin
                    if not Confirm('Czy na pewno wyczyścić bufor importu płac? Operacja jest nieodwracalna.') then
                        exit;

                    SalImportBuffer.DeleteAll(true);
                    CurrPage.Update(false);
                end;
            }
        }
    }
}
```

---

## 8. Tworzenie XMLportu importu

### Analiza struktury pliku Symfonii

Przed implementacją XMLportu należy zrozumieć format pliku eksportu. Plik z Symfonii nie jest plikiem XML — jest to własny format blokowy z klamrami, stosowany przez Symfonia ERP Kadry i Płace.

Poniżej fragment pliku `KP45_0.txt` z zaznaczonymi istotnymi elementami:

```text
INFO{                                      ← blok z metadanymi programu (pomijany)
    Nazwa programu =Symfonia ERP Kadry i Płace 22.05.101.0
    ...
    Kontrahent{                            ← zagnieżdżony blok (pomijany)
        kod =PUT
        nazwa =Politechnika Poznańska
        ...
    }
}
Dokument{                                  ← blok dokumentu płacowego
    NrKolejny =0
    Nazwa =PŁACE 02/2024                  ← numer dokumentu → Document No.
    DataOper =2024-04-05                  ← data operacji → Posting Date
    ...
    Zapis{                                 ← pojedyncze księgowanie
        ZAP/ZAK =P
        WN/MA =WN                         ← kierunek → Debit Credit
        Kwota =6465.1500                  ← kwota → Amount
        Konto =230-001                    ← konto → Account No.
        Opis =kwota netto                 ← opis → Description
        ...
    }
    Zapis{                                 ← kolejne księgowanie
        ZAP/ZAK =K
        WN/MA =MA
        Kwota =6465.1500
        Konto =131-001
        Opis =kwota netto
        ...
    }
    ...                                    ← kolejne bloki Zapis{}
}
```

**Kluczowe obserwacje:**

| Element | Opis |
|---|---|
| Separator klucz/wartość | Spacja i znak `=`: `Nazwa =PŁACE 02/2024` |
| Wcięcia | Tabulatory — nie mają znaczenia semantycznego |
| Otwarcie bloku | Nazwa bloku zakończona `{`, np. `Dokument{` |
| Zamknięcie bloku | Wiersz zawierający tylko `}` (poprzedzony tabulatorem) |
| Separator dziesiętny | Kropka: `6465.1500` |
| Format daty | ISO 8601: `2024-04-05` |
| Pole `ZAP/ZAK` | `P` lub `K` — typ zapisu; oba typy są importowane |

**Strategia parsowania — maszyna stanów:**

Ponieważ format jest hierarchiczny (bloki w blokach), XMLport nie może mapować pól bezpośrednio. Zastosowana zostanie maszyna stanów śledząca, który blok jest aktualnie przetwarzany:

```
Stan początkowy → [napotkano "Dokument{"] → Stan: InDocument
InDocument      → [napotkano "Zapis{"]    → Stan: InZapis
InZapis         → [napotkano "}"]         → Zapisz wiersz bufora → Stan: InDocument
InDocument      → [napotkano "}"]         → Stan: początkowy
```

---

### Krok 8.1 Definicja XMLportu w trybie VariableText

#### Cel kroku

Utworzyć plik XMLportu z trybem `VariableText`, który odczytuje każdy wiersz pliku jako dwa pola: klucz (przed `=`) i wartość (po `=`).

#### Co należy zrobić

1. W katalogu `src/xmlport/` utworzyć plik `Xml50100.SalImportXMLPort.al`.
2. Zdefiniować właściwości obiektu XMLport.
3. Dodać sekcję `schema` z elementem tablicowym i dwoma polami tekstowymi.

#### Kod / polecenia

```al
// Plik: src/xmlport/Xml50100.SalImportXMLPort.al
xmlport 50100 "Sal. Import XMLPort"
{
    Caption = 'Import płac z Symfonii';
    Direction = Import;
    // VariableText — tryb pliku tekstowego z separatorem pól
    Format = VariableText;
    // Separator pól: znak '=' dzieli każdy wiersz na klucz i wartość
    FieldSeparator = '=';
    // Separator rekordów: koniec wiersza (domyślny dla Windows: CRLF)
    RecordSeparator = '<NewLine>';
    // Kodowanie pliku eksportowanego z Symfonii
    TextEncoding = UTF8;

    schema
    {
        textelement(Root)
        {
            // Każdy wiersz pliku staje się jednym "rekordem" powiązanym z tabelą bufora
            tableelement(SalImportBuffer; "Sal. Import Buffer")
            {
                XmlName = 'FileLine';
                // AutoSave = false — wyłączenie automatycznego Insert po każdym wierszu;
                // wiersz bufora jest zapisywany ręcznie dopiero po odczytaniu całego bloku Zapis{}
                AutoSave = false;
                AutoReplace = false;
                AutoUpdate = false;

                // Część wiersza przed znakiem '=' — nazwa klucza (np. "		WN/MA ")
                textelement(RawKey) { }
                // Część wiersza po znaku '=' — wartość (np. "WN")
                textelement(RawValue) { }
            }
        }
    }

    var
        // Zmienne stanu maszyny stanów
        InDocument: Boolean;
        InZapis: Boolean;
        // Akumulatory danych z bieżącego bloku Dokument{}
        AccDocumentNo: Code[20];
        AccPostingDate: Date;
        // Akumulatory danych z bieżącego bloku Zapis{}
        AccDebitCredit: Integer;  // 0 = puste, 1 = WN, 2 = MA
        AccAmount: Decimal;
        AccAccountNo: Code[20];
        AccDescription: Text[100];
}
```

#### Wyjaśnienie

1. `FieldSeparator = '='` — BC dzieli każdy wiersz na pola przy każdym wystąpieniu znaku `=`. Ponieważ schemat definiuje tylko dwa elementy (`RawKey` i `RawValue`), dodatkowe pola (jak w `NumerDokDlaRK =numer = 0`) są cicho ignorowane.

2. `AutoSave = false` — kluczowa właściwość. Bez niej BC próbowałby wstawić rekord do tabeli bufora po każdym wierszu pliku (nawet po wierszu `Dokument{`), co kończyłoby się błędem. Dzięki `false` programista ma pełną kontrolę nad tym, kiedy rekord jest faktycznie zapisywany.

3. `AccDebitCredit: Integer` — pola typu `Option` nie mogą być deklarowane jako lokalne zmienne z własnym zestawem wartości. Zamiast tego używamy `Integer`: wartość `1` odpowiada indeksowi `WN` w `OptionMembers`, a `2` odpowiada `MA`. Pole `Debit Credit` w tabeli akceptuje przypisanie wartości całkowitoliczbowej.

4. `TextEncoding = UTF8` — plik `KP45_0.txt` jest zakodowany w UTF-8. Jeśli eksport z Symfonii ma inne kodowanie (np. Windows-1250), należy zmienić na `TextEncoding = MSDos`.

**Analogia / kontekst praktyczny:**

Maszyna stanów w XMLporcie działa jak czytelnik czytający dokument i przyklejający karteczki. Na początku karteczka mówi „jestem przed dokumentem". Gdy trafi na wiersz `Dokument{`, zmienia karteczkę na „jestem w dokumencie". Gdy trafi na `Zapis{`, zmienia na „jestem w zapisie". Dopiero gdy widzi `}` zamykający Zapis, klei dane do kartki i wkłada ją do szuflady (Insert do tabeli).

#### Sprawdzenie

Skompilować projekt. Brak błędów kompilacji.

#### Efekt

XMLport istnieje na serwerze BC, ale jeszcze nie zawiera logiki parsowania.

#### Typowe problemy

1. Błąd `FieldSeparator property is not valid for XML format` — właściwość `FieldSeparator` działa tylko z `Format = VariableText`; upewnić się, że oba ustawienia są obecne.
2. Błąd `AutoSave is not a valid property` — w starszych wersjach AL właściwość może mieć inną nazwę; sprawdzić w dokumentacji BC swojej wersji.

---

### Krok 8.2 Implementacja maszyny stanów w triggerze `OnBeforeInsertRecord`

#### Cel kroku

Dodać trigger `OnBeforeInsertRecord` do elementu tablicowego. Trigger będzie wywoływany dla każdego wiersza pliku i na podstawie zawartości klucza będzie aktualizował stan maszyny oraz — przy zamknięciu bloku `Zapis{}` — ręcznie wstawiał rekord do tabeli bufora.

#### Co należy zrobić

1. Wewnątrz bloku `tableelement(SalImportBuffer; ...)` dodać trigger `OnBeforeInsertRecord`.
2. Zaimplementować logikę `case` rozpoznającą klucze z pliku Symfonii.

#### Kod / polecenia

```al
                trigger OnBeforeInsertRecord()
                var
                    TrimmedKey: Text;
                    TrimmedValue: Text;
                begin
                    // Usunięcie wcięć (tabulatorów) i spacji z klucza oraz wartości
                    TrimmedKey   := UpperCase(RawKey.Trim());
                    TrimmedValue := RawValue.Trim();

                    case TrimmedKey of

                        // === Zarządzanie blokami ===

                        'DOKUMENT{':
                            // Wejście w blok dokumentu; reset danych nagłówkowych
                            begin
                                InDocument := true;
                                Clear(AccDocumentNo);
                                Clear(AccPostingDate);
                            end;

                        'ZAPIS{':
                            // Wejście w blok zapisu (tylko gdy jesteśmy w dokumencie)
                            if InDocument then begin
                                InZapis := true;
                                // Reset akumulatorów dla nowego zapisu
                                AccDebitCredit := 0;
                                Clear(AccAmount);
                                Clear(AccAccountNo);
                                Clear(AccDescription);
                            end;

                        '}':
                            if InZapis then begin
                                // Zamknięcie bloku Zapis{} — wstawienie wiersza do bufora
                                InZapis := false;
                                SalImportBuffer.Init();
                                SalImportBuffer."Entry No."    := 0;  // AutoIncrement wypełni wartość
                                SalImportBuffer."Document No." := AccDocumentNo;
                                SalImportBuffer."Posting Date" := AccPostingDate;
                                SalImportBuffer."Debit Credit" := AccDebitCredit;
                                SalImportBuffer.Amount         := AccAmount;
                                SalImportBuffer."Account No."  := AccAccountNo;
                                SalImportBuffer.Description    := AccDescription;
                                SalImportBuffer.Insert();
                            end else
                                // Zamknięcie bloku Dokument{} lub INFO{} / Kontrahent{}
                                if InDocument then
                                    InDocument := false;

                        // === Pola nagłówka Dokument{} ===

                        'NAZWA':
                            // Pole "Nazwa" z nagłówka — numer dokumentu płacowego
                            if InDocument and not InZapis then
                                AccDocumentNo := CopyStr(TrimmedValue, 1, MaxStrLen(AccDocumentNo));

                        'DATAOPER':
                            // Pole "DataOper" — data operacji w formacie rrrr-MM-dd (ISO 8601)
                            if InDocument and not InZapis then
                                if TrimmedValue <> '' then
                                    Evaluate(AccPostingDate, TrimmedValue, 9);

                        // === Pola bloku Zapis{} ===

                        'WN/MA':
                            if InZapis then
                                case TrimmedValue of
                                    'WN': AccDebitCredit := 1;  // indeks opcji WN
                                    'MA': AccDebitCredit := 2;  // indeks opcji MA
                                end;

                        'KWOTA':
                            // Wartość z separatorem dziesiętnym '.' — Evaluate obsłuży konwersję
                            if InZapis then
                                if TrimmedValue <> '' then
                                    Evaluate(AccAmount, TrimmedValue);

                        'KONTO':
                            if InZapis then
                                AccAccountNo := CopyStr(TrimmedValue, 1, MaxStrLen(AccAccountNo));

                        'OPIS':
                            if InZapis then
                                AccDescription := CopyStr(TrimmedValue, 1, MaxStrLen(AccDescription));

                        // Wszystkie inne klucze (ZAP/ZAK, NumerDokDlaRK, Równoległy itp.)
                        // są celowo pomijane — case nie ma dla nich gałęzi
                    end;
                end;
```

#### Wyjaśnienie

1. **`RawKey.Trim()`** — usuwa tabulatory i spacje z początku i końca klucza. Bez tego `'\t\tWN/MA '` nie pasowałoby do `'WN/MA'` w instrukcji `case`.

2. **`UpperCase(...)`** — normalizacja wielkości liter. Dzięki temu `'Nazwa'`, `'NAZWA'` i `'nazwa'` wszystkie pasują do jednej gałęzi `case`.

3. **Obsługa `'}'`** — logika kolejności sprawdzania stanu:
   - Jeśli `InZapis = true` → zamknięcie bloku Zapis (wstaw rekord).
   - Jeśli `InDocument = true` i `InZapis = false` → zamknięcie bloku Dokument.
   - Jeśli oba `false` → zamknięcie bloku INFO lub Kontrahent (brak akcji).
   Bez tej kolejności klamra zamykająca `INFO{` mogłaby zostać błędnie zinterpretowana.

4. **`Evaluate(AccPostingDate, TrimmedValue, 9)`** — parametr `9` oznacza format ISO 8601 (`rrrr-MM-dd`). Bez tego parametru BC próbowałby użyć regionalnego formatu daty użytkownika.

5. **`CopyStr(TrimmedValue, 1, MaxStrLen(AccAccountNo))`** — bezpieczne kopiowanie z obcięciem do maksymalnej długości docelowej zmiennej. `MaxStrLen` zwraca zadeklarowaną długość zmiennej (`Code[20]` → 20). Chroni przed błędem przepełnienia, gdy wartość z pliku jest dłuższa niż pole docelowe.

6. **Pola nieistotne** (`ZAP/ZAK`, `NumerDokDlaRK`, `IdDlaRozl`, `Równoległy`) — instrukcja `case` nie ma dla nich gałęzi, więc są automatycznie ignorowane. Jest to celowe — nie są potrzebne do importu do dziennika głównego.

**Przewodnik po Evaluate:**

| Wywołanie | Przeznaczenie |
|---|---|
| `Evaluate(AccPostingDate, Value, 9)` | Konwersja daty z formatu ISO `rrrr-MM-dd` |
| `Evaluate(AccAmount, Value)` | Konwersja liczby dziesiętnej z kropką jako separatorem |
| `Evaluate(AccAmount, Value, 9)` | Konwersja liczby w formacie niezależnym od ustawień regionalnych |

#### Sprawdzenie

Po skompilowaniu i opublikowaniu projektu otworzyć stronę bufora w BC i kliknąć `Importuj płace`. Wybrać plik `KP45_0.txt`. Po zakończeniu importu lista powinna zawierać 28 wierszy (tyle bloków `Zapis{}` zawiera plik przykładowy).

Przykładowe pierwsze dwa wiersze po imporcie:

```
Nr poz. | Nr dokumentu | Data księgowania | Nr konta | WN/MA | Kwota    | Opis
1       | PŁACE 02/2024 | 05.04.2024      | 230-001  | WN    | 6465,15  | kwota netto
2       | PŁACE 02/2024 | 05.04.2024      | 131-001  | MA    | 6465,15  | kwota netto
```

#### Efekt

XMLport poprawnie parsuje format blokowy Symfonii i wypełnia tabelę buforową.

#### Typowe problemy

1. Bufor zawiera 0 wierszy po imporcie — najczęstszy powód: błąd kodowania pliku. Zmienić `TextEncoding = UTF8` na `TextEncoding = MSDos` lub odwrotnie.
2. Bufor zawiera mniej niż 28 wierszy — jeden z bloków `Zapis{}` w pliku ma niestandardowy format; dodać obsługę błędów lub sprawdzić plik źródłowy.
3. Kwota `Amount` wynosi `0` we wszystkich wierszach — separator dziesiętny w pliku to przecinek zamiast kropki. Rozwiązanie opisane w sekcji Typowe problemy poniżej.
4. Data `Posting Date` jest pusta — format daty w pliku różni się od ISO 8601; sprawdzić wartość pola `DataOper` w pliku i dostosować parametr `Evaluate`.

---

### Krok 8.3 Obsługa kodowania polskich znaków

#### Cel kroku

Zweryfikować kodowanie pliku eksportu i upewnić się, że polskie znaki są poprawnie wyświetlane w kolumnie `Opis` bufora.

#### Co należy zrobić

1. Sprawdzić kodowanie pliku przed importem.
2. Dostosować właściwość `TextEncoding` XMLportu.

#### Kod / polecenia

Sprawdzenie kodowania pliku na macOS:

```bash
file -I KP45_0.txt
```

Oczekiwany wynik dla UTF-8:
```
KP45_0.txt: text/plain; charset=utf-8
```

Oczekiwany wynik dla Windows-1250:
```
KP45_0.txt: text/plain; charset=iso-8859-2
```

Konwersja pliku z Windows-1250 na UTF-8 (jeśli potrzebna):

```bash
iconv -f windows-1250 -t utf-8 KP45_0.txt -o KP45_0_utf8.txt
```

Jeśli plik jest w Windows-1250, zmienić w XMLporcie:

```al
TextEncoding = MSDos;  // BC używa MSDos jako odpowiednika Windows-1250 dla języka polskiego
```

#### Wyjaśnienie

Symfonia ERP na starszych konfiguracjach Windows eksportuje pliki w kodowaniu Windows-1250 (strona kodowa 1250, używana w Polsce). BC przy ustawieniu `TextEncoding = UTF8` interpretuje te bajty jako UTF-8, co powoduje błędne wyświetlanie polskich znaków (np. `skÅ‚adka` zamiast `składka`).

**Tabela kodowań AL XMLport:**

| Wartość `TextEncoding` | Odpowiednik | Kiedy stosować |
|---|---|---|
| `UTF8` | UTF-8 | Nowsze wersje Symfonii; pliki zkonwertowane |
| `MSDos` | Windows-1250 (dla PL) | Starsze eksporty Symfonii; oryginalne pliki Windows |
| `UTF16` | UTF-16 | Rzadko stosowane w eksportach Symfonii |

#### Sprawdzenie

Po imporcie kolumna `Opis` powinna wyświetlać poprawne polskie znaki: `składka na FGŚP za pracownika`, `składka na Fundusz Pracy za pracownika` itp.

#### Efekt

Bufor przechowuje i wyświetla polskie znaki diakrytyczne bez zniekształceń.

#### Typowe problemy

1. `skÅ‚adka` lub podobne znaki — plik jest Windows-1250, a XMLport ma `UTF8`; zmienić na `MSDos`.
2. Znaki `?` lub czarne prostokąty — odwrotna sytuacja: plik UTF-8, XMLport ma `MSDos`; zmienić na `UTF8`.

---

### Pełny kod pliku `Xml50100.SalImportXMLPort.al`

```al
// Plik: src/xmlport/Xml50100.SalImportXMLPort.al
xmlport 50100 "Sal. Import XMLPort"
{
    Caption = 'Import płac z Symfonii';
    Direction = Import;
    Format = VariableText;
    FieldSeparator = '=';
    RecordSeparator = '<NewLine>';
    TextEncoding = UTF8;

    schema
    {
        textelement(Root)
        {
            tableelement(SalImportBuffer; "Sal. Import Buffer")
            {
                XmlName = 'FileLine';
                AutoSave = false;
                AutoReplace = false;
                AutoUpdate = false;

                textelement(RawKey) { }
                textelement(RawValue) { }

                trigger OnBeforeInsertRecord()
                var
                    TrimmedKey: Text;
                    TrimmedValue: Text;
                begin
                    TrimmedKey   := UpperCase(RawKey.Trim());
                    TrimmedValue := RawValue.Trim();

                    case TrimmedKey of
                        'DOKUMENT{':
                            begin
                                InDocument := true;
                                Clear(AccDocumentNo);
                                Clear(AccPostingDate);
                            end;
                        'ZAPIS{':
                            if InDocument then begin
                                InZapis := true;
                                AccDebitCredit := 0;
                                Clear(AccAmount);
                                Clear(AccAccountNo);
                                Clear(AccDescription);
                            end;
                        '}':
                            if InZapis then begin
                                InZapis := false;
                                SalImportBuffer.Init();
                                SalImportBuffer."Entry No."    := 0;
                                SalImportBuffer."Document No." := AccDocumentNo;
                                SalImportBuffer."Posting Date" := AccPostingDate;
                                SalImportBuffer."Debit Credit" := AccDebitCredit;
                                SalImportBuffer.Amount         := AccAmount;
                                SalImportBuffer."Account No."  := AccAccountNo;
                                SalImportBuffer.Description    := AccDescription;
                                SalImportBuffer.Insert();
                            end else
                                if InDocument then
                                    InDocument := false;
                        'NAZWA':
                            if InDocument and not InZapis then
                                AccDocumentNo := CopyStr(TrimmedValue, 1, MaxStrLen(AccDocumentNo));
                        'DATAOPER':
                            if InDocument and not InZapis then
                                if TrimmedValue <> '' then
                                    Evaluate(AccPostingDate, TrimmedValue, 9);
                        'WN/MA':
                            if InZapis then
                                case TrimmedValue of
                                    'WN': AccDebitCredit := 1;
                                    'MA': AccDebitCredit := 2;
                                end;
                        'KWOTA':
                            if InZapis then
                                if TrimmedValue <> '' then
                                    Evaluate(AccAmount, TrimmedValue);
                        'KONTO':
                            if InZapis then
                                AccAccountNo := CopyStr(TrimmedValue, 1, MaxStrLen(AccAccountNo));
                        'OPIS':
                            if InZapis then
                                AccDescription := CopyStr(TrimmedValue, 1, MaxStrLen(AccDescription));
                    end;
                end;
            }
        }
    }

    var
        InDocument: Boolean;
        InZapis: Boolean;
        AccDocumentNo: Code[20];
        AccPostingDate: Date;
        AccDebitCredit: Integer;
        AccAmount: Decimal;
        AccAccountNo: Code[20];
        AccDescription: Text[100];
}
```

---

## 9. Tworzenie codeunitu przetwarzania

Codeunit `Sal. Import Mgt.` zawiera procedurę `CreateJournalLines`, która odczytuje wiersze z tabeli bufora i tworzy z nich wiersze dziennika głównego BC (`Gen. Journal Line`). Uwzględnia logikę numeru dokumentu opisaną w punkcie 3.2 specyfikacji.

### Krok 9.1 Definicja codeunitu i procedura tworzenia wierszy dziennika

#### Cel kroku

Utworzyć codeunit z procedurą przetwarzającą każdy wiersz bufora na wiersz `Gen. Journal Line`.

#### Co należy zrobić

1. W katalogu `src/codeunit/` utworzyć plik `Cod50100.SalImportMgt.al`.
2. Zaimplementować procedurę `CreateJournalLines`.

#### Kod / polecenia

```al
// Plik: src/codeunit/Cod50100.SalImportMgt.al
codeunit 50100 "Sal. Import Mgt."
{
    Caption = 'Zarządzanie importem płac';

    procedure CreateJournalLines()
    var
        SalImportBuffer: Record "Sal. Import Buffer";
        GenJournalLine: Record "Gen. Journal Line";
        GenJournalBatch: Record "Gen. Journal Batch";
        // === Wartości tymczasowe — docelowo zastąpić odczytem z tabeli ustawień (punkt 2.1) ===
        JournalTemplateName: Code[10];
        JournalBatchName: Code[10];
        // =====================================================================================
        LineNo: Integer;
    begin
        JournalTemplateName := 'PK';
        JournalBatchName    := 'PLACE';

        if SalImportBuffer.IsEmpty() then begin
            Message('Bufor importu jest pusty. Najpierw zaimportuj plik z Symfonii.');
            exit;
        end;

        // Sprawdzenie czy instancja dziennika istnieje w systemie
        if not GenJournalBatch.Get(JournalTemplateName, JournalBatchName) then
            Error('Instancja dziennika %1 / %2 nie istnieje. Utwórz ją przed importem.',
                JournalTemplateName, JournalBatchName);

        // Wyznaczenie numeru ostatniej linii w dzienniku — nowe wiersze dodajemy po niej
        GenJournalLine.SetRange("Journal Template Name", JournalTemplateName);
        GenJournalLine.SetRange("Journal Batch Name", JournalBatchName);
        if GenJournalLine.FindLast() then
            LineNo := GenJournalLine."Line No."
        else
            LineNo := 0;

        // Przetwarzanie każdego wiersza bufora
        SalImportBuffer.FindSet();
        repeat
            // Numerowanie wierszy co 10 000 — standard BC umożliwiający późniejsze wstawianie
            LineNo += 10000;

            GenJournalLine.Init();
            GenJournalLine."Journal Template Name" := JournalTemplateName;
            GenJournalLine."Journal Batch Name"    := JournalBatchName;
            GenJournalLine."Line No."              := LineNo;
            GenJournalLine."Account Type"          := GenJournalLine."Account Type"::"G/L Account";
            GenJournalLine."Account No."           := SalImportBuffer."Account No.";
            GenJournalLine."Posting Date"          := SalImportBuffer."Posting Date";
            GenJournalLine.Description             := SalImportBuffer.Description;

            // Konwersja WN/MA na podpisaną kwotę: WN → dodatnia (debet), MA → ujemna (kredyt)
            if SalImportBuffer."Debit Credit" = SalImportBuffer."Debit Credit"::WN then
                GenJournalLine.Amount := SalImportBuffer.Amount
            else
                GenJournalLine.Amount := -SalImportBuffer.Amount;

            // Logika numeru dokumentu zgodna z punktem 3.2 specyfikacji:
            // jeśli instancja nie ma serii numeracji — użyj pola "Nazwa" z Symfonii jako nr dok.
            // jeśli ma serię numeracji — BC nada nr sam; "Nazwa" trafi do zewnętrznego nr dok.
            if GenJournalBatch."No. Series" = '' then
                GenJournalLine."Document No." := SalImportBuffer."Document No."
            else
                GenJournalLine."External Document No." := SalImportBuffer."Document No.";

            GenJournalLine.Insert(true);
        until SalImportBuffer.Next() = 0;

        Message('Utworzono wiersze dziennika %1 / %2 na podstawie bufora importu.',
            JournalTemplateName, JournalBatchName);
    end;
}
```

#### Wyjaśnienie

1. **`GenJournalLine.Init()`** — inicjalizuje rekord wartościami domyślnymi pól tabeli. Wymagane przed `Insert` — wypełnia pola, których nie ustawiamy ręcznie (typ dokumentu, waluta itp.).

2. **Konwersja kwoty:** Pole `Amount` w `Gen. Journal Line` jest podpisane: wartość dodatnia = debet (WN), ujemna = kredyt (MA). Bufor przechowuje kwotę zawsze jako wartość bezwzględną, a kierunek w osobnym polu — to czytelniejsze i mniej podatne na błędy ręczne.

3. **Logika numeru dokumentu (punkt 3.2 specyfikacji):**
   - `No. Series = ''` → pole `Nazwa` z Symfonii (`PŁACE 02/2024`) staje się numerem dokumentu w dzienniku.
   - `No. Series ≠ ''` → BC generuje numer dokumentu samodzielnie z serii; `Nazwa` z Symfonii trafia do pola `External Document No.` (Zewnętrzny nr dokumentu).

4. **`GenJournalLine.Insert(true)`** — parametr `true` uruchamia triggery walidacji na rekordzie. Zapewnia spójność z logiką BC (walidacja konta, daty itp.).

> ⚠️ **Uwaga:** Hardcoded wartości `'PK'` i `'PLACE'` są tymczasowe. Docelowo należy je zastąpić odczytem z tabeli ustawień importu płac (punkt 2.1 specyfikacji projektu).

#### Sprawdzenie

1. Upewnić się, że w BC istnieje szablon dziennika `PK` z instancją `PLACE`.
2. Na stronie bufora kliknąć `Utwórz wiersze dziennika`.
3. Otworzyć w BC Dzienniki główne → szablon `PK` → instancja `PLACE`. Powinno pojawić się 28 wierszy z kwotami zgodnymi z plikiem `KP45_0.txt`.

Przykład poprawnie utworzonych wierszy:

```
Nr dok.        | Data księ.  | Nr konta | Opis                            | Kwota
PŁACE 02/2024  | 05-04-2024  | 230-001  | kwota netto                     | 6 465,15
PŁACE 02/2024  | 05-04-2024  | 131-001  | kwota netto                     | -6 465,15
PŁACE 02/2024  | 05-04-2024  | 406-001  | składka na FGŚP za pracownika   | 9,00
PŁACE 02/2024  | 05-04-2024  | 220-301  | składka na FGŚP za pracownika   | -9,00
```

#### Efekt

Codeunit przetwarza bufor i tworzy gotowe do zaksięgowania wiersze dziennika głównego.

#### Typowe problemy

1. `Gen. Journal Batch does not exist` — instancja dziennika nie istnieje; utworzyć ją w BC lub zmienić zmienne w codeunicie.
2. Wiersze dziennika nie bilansują się (suma ≠ 0) — dane w pliku Symfonii są niezbalansowane; sprawdzić plik źródłowy.
3. `Account No. must not be blank` — pole `Konto` w jednym z bloków `Zapis{}` było puste; sprawdzić plik.

---

### Pełny kod pliku `Cod50100.SalImportMgt.al`

```al
// Plik: src/codeunit/Cod50100.SalImportMgt.al
codeunit 50100 "Sal. Import Mgt."
{
    Caption = 'Zarządzanie importem płac';

    procedure CreateJournalLines()
    var
        SalImportBuffer: Record "Sal. Import Buffer";
        GenJournalLine: Record "Gen. Journal Line";
        GenJournalBatch: Record "Gen. Journal Batch";
        JournalTemplateName: Code[10];
        JournalBatchName: Code[10];
        LineNo: Integer;
    begin
        // === Wartości tymczasowe — docelowo zastąpić odczytem z tabeli ustawień (punkt 2.1) ===
        JournalTemplateName := 'PK';
        JournalBatchName    := 'PLACE';
        // =====================================================================================

        if SalImportBuffer.IsEmpty() then begin
            Message('Bufor importu jest pusty. Najpierw zaimportuj plik z Symfonii.');
            exit;
        end;

        if not GenJournalBatch.Get(JournalTemplateName, JournalBatchName) then
            Error('Instancja dziennika %1 / %2 nie istnieje. Utwórz ją przed importem.',
                JournalTemplateName, JournalBatchName);

        GenJournalLine.SetRange("Journal Template Name", JournalTemplateName);
        GenJournalLine.SetRange("Journal Batch Name", JournalBatchName);
        if GenJournalLine.FindLast() then
            LineNo := GenJournalLine."Line No."
        else
            LineNo := 0;

        SalImportBuffer.FindSet();
        repeat
            LineNo += 10000;

            GenJournalLine.Init();
            GenJournalLine."Journal Template Name" := JournalTemplateName;
            GenJournalLine."Journal Batch Name"    := JournalBatchName;
            GenJournalLine."Line No."              := LineNo;
            GenJournalLine."Account Type"          := GenJournalLine."Account Type"::"G/L Account";
            GenJournalLine."Account No."           := SalImportBuffer."Account No.";
            GenJournalLine."Posting Date"          := SalImportBuffer."Posting Date";
            GenJournalLine.Description             := SalImportBuffer.Description;

            if SalImportBuffer."Debit Credit" = SalImportBuffer."Debit Credit"::WN then
                GenJournalLine.Amount := SalImportBuffer.Amount
            else
                GenJournalLine.Amount := -SalImportBuffer.Amount;

            if GenJournalBatch."No. Series" = '' then
                GenJournalLine."Document No." := SalImportBuffer."Document No."
            else
                GenJournalLine."External Document No." := SalImportBuffer."Document No.";

            GenJournalLine.Insert(true);
        until SalImportBuffer.Next() = 0;

        Message('Utworzono wiersze dziennika %1 / %2 na podstawie bufora importu.',
            JournalTemplateName, JournalBatchName);
    end;
}
```

---

## 10. Publikacja i testowanie rozszerzenia

### Krok 10.1 Kompilacja i publikacja całego projektu

#### Cel kroku

Zbudować rozszerzenie i wdrożyć je na serwerze BC.

#### Co należy zrobić

1. Upewnić się, że wszystkie cztery pliki `.al` zostały zapisane.
2. Nacisnąć `Ctrl+F5` (Publish without Debugging).
3. Poczekać na `Extension published successfully` w oknie Output.

#### Kod / polecenia

```text
Ctrl+F5  — Publikuj bez debugowania (zalecane)
F5       — Publikuj z debugowaniem (umożliwia punkty przerwań)
```

#### Wyjaśnienie

Wdrożenie kompiluje pliki `.al` do pakietu `.app`, przesyła go na serwer i instaluje rozszerzenie w bieżącej firmie BC.

#### Sprawdzenie

W wyszukiwarce BC wpisać „Bufor importu płac". Strona powinna pojawić się na liście wyników.

#### Efekt

Rozszerzenie jest zainstalowane na serwerze BC.

#### Typowe problemy

1. `The request for service failed` — BC nie jest uruchomiony lub adres serwera w `launch.json` jest błędny.
2. `You do not have permission` — konto BC nie ma uprawnień `D365 Extension Mgt.`.

---

### Krok 10.2 Testowy import pliku KP45_0.txt

#### Cel kroku

Zaimportować plik `KP45_0.txt` i zweryfikować poprawność danych w buforze.

#### Co należy zrobić

1. Otworzyć stronę „Bufor importu płac" w BC.
2. Kliknąć `Importuj płace` i wybrać plik `KP45_0.txt`.
3. Sprawdzić liczbę wierszy, wartości kwot i polskie znaki.
4. Kliknąć `Utwórz wiersze dziennika` i otworzyć dziennik PK/PLACE.

#### Sprawdzenie

Po imporcie bufor powinien zawierać **28 wierszy** (liczba bloków `Zapis{}` w pliku `KP45_0.txt`). Suma kwot z kolumny `WN/MA = WN` powinna wynosić `19 843,20` (zgodnie z polem `Kwota =19843.2000` w nagłówku dokumentu).

Weryfikacja sumy z filtrowania:

```
Filtr: Debit Credit = WN → suma Amount = 19 843,20
Filtr: Debit Credit = MA → suma Amount = 19 843,20
```

Obie sumy muszą być równe — to warunek konieczny poprawnego zaksięgowania.

#### Efekt

Rozszerzenie importuje dane z pliku Symfonii i tworzy prawidłowe wiersze dziennika głównego.

#### Typowe problemy

1. Bufor zawiera 0 wierszy — problem z kodowaniem; zmienić `TextEncoding` w XMLporcie.
2. Bufor zawiera mniej niż 28 wierszy — sprawdzić czy plik nie został zmieniony lub czy nie wystąpił błąd podczas importu (otworzyć panel `Output` w VS Code).
3. Suma kwot WN ≠ MA — plik Symfonii zawiera niezbalansowane zapisy; sprawdzić plik źródłowy.

---

## 11. Podsumowanie

### Wykonane kroki

1. Zainstalowano rozszerzenie AL Language w VS Code na macOS.
2. Zainicjalizowano projekt AL z plikiem `app.json` i strukturą folderów.
3. Skonfigurowano `launch.json` z danymi połączenia do zdalnego serwera BC.
4. Pobrano symbole ze zdalnego serwera (Download Symbols).
5. Przeanalizowano strukturę pliku `KP45_0.txt` — format blokowy Symfonia ERP z separatorem `=`.
6. Utworzono tabelę `Sal. Import Buffer` (nr 50100) z 7 polami i 2 kluczami.
7. Utworzono stronę `Sal. Import Buffer` (nr 50100) z widokiem listowym i 3 akcjami.
8. Utworzono XMLport `Sal. Import XMLPort` (nr 50100) z trybem `VariableText` i maszyną stanów parsującą bloki `Dokument{}` i `Zapis{}`.
9. Zaimplementowano obsługę zamknięcia bloku `}` jako trigger zapisu wiersza do bufora.
10. Utworzono codeunit `Sal. Import Mgt.` (nr 50100) z procedurą `CreateJournalLines`.
11. Zaimplementowano konwersję WN/MA na podpisaną kwotę w `Gen. Journal Line`.
12. Zaimplementowano logikę numeru dokumentu (seria numeracji vs. pole `Nazwa`).
13. Opublikowano rozszerzenie i przeprowadzono testowy import pliku `KP45_0.txt`.
14. Zweryfikowano bilans kwot WN = MA w zaimportowanych danych.

### Mapa plików projektu

| Plik | Obiekt AL | Rola |
|---|---|---|
| `src/table/Tab50100.SalImportBuffer.al` | Table 50100 | Tabela buforowa z 7 polami odpowiadającymi strukturze pliku Symfonii |
| `src/page/Pag50100.SalImportBuffer.al` | Page 50100 | Strona listowa z widokiem bufora i akcjami Import / Utwórz wiersze / Wyczyść |
| `src/xmlport/Xml50100.SalImportXMLPort.al` | XMLport 50100 | Parsowanie formatu blokowego Symfonii metodą maszyny stanów |
| `src/codeunit/Cod50100.SalImportMgt.al` | Codeunit 50100 | Logika tworzenia wierszy `Gen. Journal Line` z bufora |
| `app.json` | — | Manifest rozszerzenia (metadane, zakres numerów) |
| `.vscode/launch.json` | — | Konfiguracja połączenia z serwerem BC |

### Możliwe kierunki dalszego rozwoju

1. **Integracja z tabelą ustawień** (punkt 2.1 specyfikacji) — zastąpienie wartości `'PK'` i `'PLACE'` odczytem z tabeli `Sal. Import Setup`.
2. **Mapowanie kont** (punkt 2.2 specyfikacji) — przed wpisaniem `Account No.` do `Gen. Journal Line` sprawdzać tabelę mapowania `konto Symfonia → konto BC`.
3. **Obsługa wielu dokumentów** — rozbudowa maszyny stanów o iterację po wielu blokach `Dokument{}` w jednym pliku eksportu.
4. **Filtrowanie po `ZAP/ZAK`** — opcjonalne ograniczenie importu tylko do zapisów `ZAP/ZAK = P` (podstawowych) z pominięciem `K` (korygujących).
5. **Filtrowanie po `Równoległy`** — oddzielny import grup `PZ` i `RZ` do różnych instancji dziennika.
6. **Walidacja bufora** — przed `CreateJournalLines` sprawdzać czy suma WN = suma MA oraz czy wszystkie numery kont istnieją w planie kont BC.
7. **Log importu** — tabela logów rejestrująca datę, użytkownika, nazwę pliku i liczbę zaimportowanych wierszy.
8. **Automatyczne czyszczenie bufora** po pomyślnym utworzeniu wierszy dziennika — opcja konfigurowana w ustawieniach.

---

*Koniec tutoriala — podpunkt 3.1 Bufor importu płac*
