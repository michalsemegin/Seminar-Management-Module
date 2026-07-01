# XMLport – Eksport listy uczestników szkoleń

## Cel

Utworzenie XMLportu **50060 Seminar Registration Export** eksportującego dane ze wszystkich
rejestracji szkoleń (`Seminar Registration Header`) wraz z uczestnikami (`Seminar Registration Line`)
do pliku XML. XMLport wywoływany z akcji „Eksport XML" na stronie **Seminar Registration List (50018)**.
Dodatkowo uzupełnienie **RoleCenter (50017)** o sekcję „Zadania" z akcją wywołującą XMLport,
oraz przypisanie profilu do zalogowanego użytkownika.

---

## Analiza struktury wynikowego pliku XML

Na podstawie zdjęcia plik ma następującą strukturę:

```xml
<?xml version="1.0" encoding="UTF-16" standalone="no"?>
<Seminar_Registration_Participant_List>
  <Seminar>                                          <!-- textelement (korzeń rejestracji) -->
    <Registration_No>R_02</Registration_No>          <!-- fieldelement: "No." z SeminarRegistrationHeader -->
    <Seminar_Code>S001</Seminar_Code>                <!-- fieldelement: "Seminar Code" -->
    <Seminar_Name>SQL Server 2019</Seminar_Name>     <!-- fieldelement: "Seminar Name" -->
    <Starting_Date>06.08.20</Starting_Date>          <!-- fieldelement: "Starting Date" -->
    <Seminar_Duration>24</Seminar_Duration>          <!-- fieldelement: "Seminar Duration" -->
    <Instructor_Name>Postmaster Warszawa</Instructor_Name>  <!-- fieldelement: "Instructor Name" (FlowField!) -->
    <Room_Name>Sala wewn. 1</Room_Name>              <!-- fieldelement: "Seminar Room Name" -->
    <Participant>                                    <!-- tableelement: SeminarRegistrationLine -->
      <Customer_No>40000</Customer_No>              <!-- fieldelement: "Bill-to Customer No." -->
      <Customer_Name>Drukarnia Akcydensowa Gryf</Customer_Name>  <!-- textelement/FlowField z tabeli Customer -->
      <Contact_No>K0002</Contact_No>                <!-- fieldelement: "Participant Contact No." -->
      <Participant_Name>Drukarnia Akcydensowa Gryf</Participant_Name>  <!-- fieldelement: "Participant Name" (FlowField!) -->
    </Participant>
    ...
  </Seminar>
  ...
</Seminar_Registration_Participant_List>
```

---

## Kluczowe decyzje techniczne

> [!IMPORTANT]
> **`Instructor Name` i `Participant Name` są FlowFieldami** – wymagają użycia `CalcFields`
> na odpowiednich `tableelement`.

> [!IMPORTANT]
> **`Customer_Name`** pochodzi z tabeli `Customer` (nie z `Seminar Registration Line`).
> Najprościej dodać go jako `textelement` z logiką w triggerze `OnBeforePassVariable`
> lub jako `fieldelement` z dedykowanym `tableelement Customer`.
> **Wybrana strategia**: Dodanie `tableelement` dla tabeli `Customer` z powiązaniem
> przez `LinkTable`/`LinkFields`, zawierającego tylko `fieldelement` `Name` z `XMLName = 'Customer_Name'`.
> Alternatywnie: globalny rekord Customer w triggerze OnAfterGetRecord na elemencie Participant.

> [!IMPORTANT]
> **Powiązanie uczestników z rejestracją** – `tableelement` dla `Seminar Registration Line`
> musi mieć właściwości:
> - `LinkTable = "Seminar Registration Header"`
> - `LinkFields = "Seminar Registration No." = FIELD("No.")`
>
> Dzięki temu każdy węzeł `<Seminar>` eksportuje tylko swoich uczestników.

> [!NOTE]
> **`MinOccurs = Zero`** na `tableelement` uczestników – gdy rejestracja nie ma uczestników,
> eksportowany jest tylko węzeł `<Seminar>` (bez `<Participant>`).

> [!NOTE]
> **`XMLName`** używane do nadania węzłom nazw z przestrzenią (np. `Seminar` zamiast
> `Seminar_Registration_Header`).

---

## Proponowane zmiany

### Nowe pliki

---

#### [NEW] `XMLports/Xml50060.SeminarRegistrationExport.al`

Struktura XMLportu:

```al
xmlport 50060 "Seminar Registration Export"
{
    Caption = 'Seminar Registration Export';
    Direction = Export;
    Format = XML;
    UseRequestPage = true;

    schema
    {
        textelement(Seminar_Registration_Participant_List)
        {
            tableelement(SeminarRegistrationHeader; "Seminar Registration Header")
            {
                XmlName = 'Seminar';
                SourceTableView = sorting("No.");
                CalcFields = "Instructor Name";   // FlowField

                fieldelement(Registration_No; SeminarRegistrationHeader."No.") { }
                fieldelement(Seminar_Code; SeminarRegistrationHeader."Seminar Code") { }
                fieldelement(Seminar_Name; SeminarRegistrationHeader."Seminar Name") { }
                fieldelement(Starting_Date; SeminarRegistrationHeader."Starting Date") { }
                fieldelement(Seminar_Duration; SeminarRegistrationHeader."Seminar Duration") { }
                fieldelement(Instructor_Name; SeminarRegistrationHeader."Instructor Name") { }
                fieldelement(Room_Name; SeminarRegistrationHeader."Seminar Room Name") { }

                tableelement(SeminarRegistrationLine; "Seminar Registration Line")
                {
                    XmlName = 'Participant';
                    MinOccurs = Zero;
                    LinkTable = SeminarRegistrationHeader;
                    LinkFields = "Seminar Registration No." = FIELD("No.");
                    CalcFields = "Participant Name";   // FlowField

                    fieldelement(Customer_No; SeminarRegistrationLine."Bill-to Customer No.") { }
                    textelement(Customer_Name) { }     // wypełniany z Customer.Name w triggerze
                    fieldelement(Contact_No; SeminarRegistrationLine."Participant Contact No.") { }
                    fieldelement(Participant_Name; SeminarRegistrationLine."Participant Name") { }

                    trigger OnAfterGetRecord()
                    var
                        Customer: Record Customer;
                    begin
                        if Customer.Get(SeminarRegistrationLine."Bill-to Customer No.") then
                            Customer_Name := Customer.Name
                        else
                            Customer_Name := '';
                    end;
                }
            }
        }
    }

    requestpage
    {
        layout { }
        actions { }
    }
}
```

---

#### [MODIFY] [Pag50018.SeminarRegistrationList.al](file:///Users/michal/Desktop/PS40/ALProject1/pages/Pag50018.SeminarRegistrationList.al)

Dodanie sekcji `actions` z akcją **Eksport XML** wywołującą XMLport:

```al
actions
{
    area(Processing)
    {
        action(ExportXML)
        {
            ApplicationArea = All;
            Caption = 'Eksport XML';
            Image = ExportXML;
            trigger OnAction()
            var
                SeminarRegExport: XmlPort "Seminar Registration Export";
            begin
                SeminarRegExport.Run();
            end;
        }
    }
}
```

---

#### [MODIFY] [Pag50017.RoleCenter.al](file:///Users/michal/Desktop/PS40/ALProject1/pages/Pag50017.RoleCenter.al)

Dodanie grupy `Tasks` (Zadania) z akcją wywołującą XMLport:

```al
group(Tasks)
{
    Caption = 'Tasks';

    action(ExportParticipants)
    {
        ApplicationArea = All;
        Caption = 'Export Participants';
        RunObject = xmlport "Seminar Registration Export";
    }
}
```

> [!NOTE]
> XMLportu nie można użyć bezpośrednio jako `RunObject` w RoleCenter.
> Akcja powinna użyć triggera `OnAction` z kodem `XmlPort.Run()`,
> analogicznie jak na stronie listy.

---

## Mapowanie pól – tabele a węzły XML

| Węzeł XML                   | Źródło                                   | Uwagi                        |
|-----------------------------|-------------------------------------------|------------------------------|
| `Registration_No`           | `SeminarRegistrationHeader."No."`         |                              |
| `Seminar_Code`              | `SeminarRegistrationHeader."Seminar Code"` |                             |
| `Seminar_Name`              | `SeminarRegistrationHeader."Seminar Name"` |                             |
| `Starting_Date`             | `SeminarRegistrationHeader."Starting Date"` |                            |
| `Seminar_Duration`          | `SeminarRegistrationHeader."Seminar Duration"` |                         |
| `Instructor_Name`           | `SeminarRegistrationHeader."Instructor Name"` | **FlowField** → CalcFields |
| `Room_Name`                 | `SeminarRegistrationHeader."Seminar Room Name"` |                        |
| `Customer_No`               | `SeminarRegistrationLine."Bill-to Customer No."` |                       |
| `Customer_Name`             | `Customer.Name`                           | Pobierany w `OnAfterGetRecord` |
| `Contact_No`                | `SeminarRegistrationLine."Participant Contact No."` |                    |
| `Participant_Name`          | `SeminarRegistrationLine."Participant Name"` | **FlowField** → CalcFields |

---

## Plan weryfikacji

### Automatyczna
- `Ctrl+Shift+B` – kompilacja projektu (brak błędów)
- Sprawdzenie brakujących tłumaczeń w pliku `.g.xlf`

### Ręczna (w Business Central)
1. Otworzyć **Seminar Registration List**
2. Kliknąć akcję **Eksport XML** – powinna pojawić się Request Page
3. Kliknąć OK – powinien zostać wygenerowany plik XML
4. Zweryfikować strukturę pliku względem zdjęcia:
   - Korzeń `<Seminar_Registration_Participant_List>`
   - Węzły `<Seminar>` dla każdej rejestracji
   - Węzły `<Participant>` tylko z uczestnikami danej rejestracji
   - Brak węzłów `<Participant>` dla rejestracji bez uczestników
5. Sprawdzić RoleCenter – obecność sekcji Zadania z akcją
6. Sprawdzić, że profil „Seminar manager" jest dostępny i można go przypisać użytkownikowi

---

## Pytania otwarte

> [!WARNING]
> **Numer obiektu XMLportu**: W projekcie są już obiekty do ~50050. Proponuję użycie **50060**.
> Czy ta numeracja jest akceptowalna?

> [!NOTE]
> **Profil użytkownika**: Profil `"Seminar manager"` jest już zdefiniowany w `Pag50017.RoleCenter.al`.
> Przypisanie do użytkownika wymaga ręcznej akcji w Business Central
> (User Personalization → Role Center). Czy chcesz, żebym dodał ten krok do instrukcji?
