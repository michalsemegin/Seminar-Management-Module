xmlport 50020 "Sal. Import XMLPort"
{
    Caption = 'Sallary Import from Symfonia';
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
                textelement(RawValue)
                {
                    MinOccurs = Zero;
                }

                trigger OnBeforeInsertRecord()
                var
                    TrimmedKey: Text;
                    TrimmedValue: Text;
                begin
                    TrimmedKey := UpperCase(RawKey.Trim());
                    TrimmedValue := RawValue.Trim();
                    case TrimmedKey of
                        'DOKUMENT{':
                            begin
                                InDocument := true;
                                Clear(AccDocumentNo);
                                Clear(AccPostingDate);
                            end;
                        'ZAPIS{':
                            begin
                                if InDocument then begin
                                    InZapis := true;
                                    AccDebitCredit := 0;
                                    Clear(AccAmount);
                                    Clear(AccAccountNo);
                                    Clear(AccDescription);
                                end;
                            end;
                        '}':
                            if InZapis then begin
                                InZapis := false;
                                SalImportBuffer.Init();
                                SalImportBuffer."Entry No." := 0;  // AutoIncrement
                                SalImportBuffer."Document No." := AccDocumentNo;
                                SalImportBuffer."Posting Date" := AccPostingDate;
                                SalImportBuffer."Debit Credit" := AccDebitCredit;
                                SalImportBuffer.Amount := AccAmount;
                                SalImportBuffer."Account No." := AccAccountNo;
                                SalImportBuffer.Description := AccDescription;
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
                                    Evaluate(AccPostingDate, TrimmedValue, 9); // data w formacie rrrr-MM-dd (9)
                        'WN/MA':
                            if InZapis then
                                case TrimmedValue of
                                    'WN':
                                        AccDebitCredit := 1;
                                    'MA':
                                        AccDebitCredit := 2;
                                end;
                        'KWOTA':
                            if InZapis then
                                if TrimmedValue <> '' then
                                    Evaluate(AccAmount, TrimmedValue, 9); // kropka jako separator dziesiętny (9)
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
        AccDebitCredit: Integer; // 0 = puste, 1 = WN, 2 = MA
        AccAmount: Decimal;
        AccAccountNo: Code[20];
        AccDescription: Text[100];
}