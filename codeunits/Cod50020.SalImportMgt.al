// Plik: src/codeunit/Cod50100.SalImportMgt.al
codeunit 50020 "Sal. Import Management"
{
    procedure CreateJournalLines()
    var
        SalImportBuffer: Record "Sal. Import Buffer";
        GenJournalLine: Record "Gen. Journal Line";
        GenJournalBatch: Record "Gen. Journal Batch";

        JournalTemplateName: Code[10];
        JournalBatchName: Code[10];

        LineNo: Integer;
    begin
        JournalTemplateName := 'PK';
        JournalBatchName := 'PLACE';

        if SalImportBuffer.IsEmpty() then begin
            Message('Import buffer is empty. Nothing to do.');
            exit;
        end;

        // Sprawdzenie czy instancja dziennika istnieje w systemie
        if not GenJournalBatch.Get(JournalTemplateName, JournalBatchName) then
            Error('General Journal Batch %1 / %2 does not exist.',
                JournalTemplateName, JournalBatchName);

        // Wyznaczenie numeru ostatniej linii w dzienniku
        GenJournalLine.SetRange("Journal Template Name", JournalTemplateName);
        GenJournalLine.SetRange("Journal Batch Name", JournalBatchName);
        if GenJournalLine.FindLast() then
            LineNo := GenJournalLine."Line No."
        else
            LineNo := 0;

        // Przetwarzanie każdego wiersza bufora
        SalImportBuffer.FindSet();
        repeat
            // Numerowanie wierszy co 10 000
            LineNo += 10000;

            GenJournalLine.Init();
            GenJournalLine."Journal Template Name" := JournalTemplateName;
            GenJournalLine."Journal Batch Name" := JournalBatchName;
            GenJournalLine."Line No." := LineNo;
            GenJournalLine."Account Type" := GenJournalLine."Account Type"::"G/L Account";
            GenJournalLine."Account No." := SalImportBuffer."Account No.";
            GenJournalLine."Posting Date" := SalImportBuffer."Posting Date";
            GenJournalLine.Description := SalImportBuffer.Description;

            // Konwersja WN/MA na podpisaną kwotę: WN → dodatnia (debet), MA → ujemna (kredyt)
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

        Message('Created Journal Lines for %1 / %2.',
            JournalTemplateName, JournalBatchName);
    end;
}