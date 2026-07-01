table 50011 "Sal. Import Buffer"
{
    Caption = 'Sallary Import Buffer';

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            AutoIncrement = true;
        }
        field(2; "Document No."; Code[20])
        {
            Caption = 'Nr dokumentu';
        }
        field(3; "Posting Date"; Date)
        {
            Caption = 'Data księgowania';
        }
        field(4; "Debit Credit"; Option)
        {
            Caption = 'WN/MA';
            OptionMembers = " ",WN,MA;
            OptionCaption = ' ,WN,MA';
        }
        field(5; Amount; Decimal)
        {
            Caption = 'Kwota';
        }
        field(6; "Account No."; Code[20])
        {
            Caption = 'Nr konta';
        }
        field(7; Description; Text[100])
        {
            Caption = 'Opis';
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
