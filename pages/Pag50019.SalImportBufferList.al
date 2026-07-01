page 50019 "Sal. Import Buffer List"
{
    ApplicationArea = All;
    Caption = 'Sallary Import Buffer List';
    PageType = List;
    SourceTable = "Sal. Import Buffer";
    UsageCategory = Lists;
    Editable = False;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Entry No."; Rec."Entry No.")
                {
                    ApplicationArea = All;
                }
                field("Document No."; Rec."Document No.")
                {
                    ApplicationArea = All;
                }
                field("Posting Date"; Rec."Posting Date")
                {
                    ApplicationArea = All;
                }
                field("Account No."; Rec."Account No.")
                {
                    ApplicationArea = All;
                }
                field("Debit Credit"; Rec."Debit Credit")
                {
                    ApplicationArea = All;
                }
                field(Amount; Rec.Amount)
                {
                    ApplicationArea = All;
                }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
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
                Caption = 'Import Payroll';
                Image = Import;
                ApplicationArea = All;

                trigger OnAction()
                var
                    SalImportXmlPort: XmlPort "Sal. Import XMLPort";
                    ImportStream: InStream;
                    FileName: Text;
                begin
                    if not UploadIntoStream(
                        'Choose file to import',
                        '',
                        'Text Files (*.txt)|*.txt|All Files (*.*)|*.*',
                        FileName,
                        ImportStream
                    ) then
                        exit;

                    SalImportXmlPort.SetSource(ImportStream);
                    SalImportXmlPort.Import();

                    Message('Import successful');
                    CurrPage.Update(false);
                end;
            }
            action(CreateJournalLines)
            {
                Caption = 'Create Journal Lines';
                Image = PostDocument;
                ApplicationArea = All;

                trigger OnAction()
                var
                    SalImportMgt: Codeunit "Sal. Import Management";
                begin
                    SalImportMgt.CreateJournalLines();
                    CurrPage.Update(false);
                end;
            }
            action(ClearBuffer)
            {
                Caption = 'Clear Buffer';
                Image = Delete;
                ApplicationArea = All;

                trigger OnAction()
                var
                    SalImportBuffer: Record "Sal. Import Buffer";
                begin
                    if not Confirm('Are you sure you want to clear the buffer?')
                    then
                        exit;
                    SalImportBuffer.DeleteAll(true);
                    CurrPage.Update(false);
                end;
            }
        }
    }
}
