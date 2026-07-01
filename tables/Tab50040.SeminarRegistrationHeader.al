Table 50040 "Seminar Registration Header"
{
    Caption = 'Seminar Registration Header';
    DataCaptionFields = "No.";
    fields
    {
        field(1; "No."; Code[20])
        {
            Caption = 'No.';
        }
        field(2; "Starting Date"; Date)
        {
            Caption = 'Starting Date';
            trigger OnValidate()
            var
                SeminarRegistrationStartingDateErr: Label 'You can only change the starting date when the status is Planning.';
            begin
                if Status <> Status::Planning then
                    Error(SeminarRegistrationStartingDateErr);
            end;
        }
        field(3; "Seminar Code"; Code[20])
        {
            Caption = 'Seminar Code';
            TableRelation = "Seminar";

            trigger OnValidate()
            var
                Seminar: Record Seminar;
                SeminarRegLine: Record "Seminar Registration Line";
                SeminarWithRegisteredLinesModifyErr: label 'Seminar with registered lines cannot be modified';
            begin
                if Seminar.Get("Seminar Code") then begin
                    Seminar.TestField(Seminar.Blocked, false);
                    "Seminar Name" := Seminar.Name;
                    "Seminar Duration" := Seminar."Seminar Duration";
                    "Minimum Participants" := Seminar."Minimum Participants";
                    "Maximum Participants" := Seminar."Maximum Participants";
                    Validate("Seminar Price", Seminar."Seminar Price");
                end else begin
                    "Seminar Name" := '';
                    "Seminar Duration" := 0;
                    "Minimum Participants" := 0;
                    "Maximum Participants" := 0;
                    "Seminar Price" := 0;
                end;

                SeminarRegLine.Reset();
                SeminarRegLine.SetRange(SeminarRegLine."Seminar Registration No.", "No.");
                if SeminarRegLine.FindSet() then
                    repeat
                        if SeminarRegLine.Registered then
                            Error(SeminarWithRegisteredLinesModifyErr);
                    until SeminarRegLine.Next() = 0;
            end;
        }
        field(4; "Seminar Name"; Text[50])
        {
            Caption = 'Seminar Name';
        }
        field(5; "Instructor Code"; Code[20])
        {
            Caption = 'Instructor Code';
            TableRelation = "Instructor";

            trigger OnValidate()
            begin
                CalcFields("Instructor Name");
            end;
        }
        field(6; "Instructor Name"; Text[100])
        {
            Caption = 'Instructor Name';
            FieldClass = FlowField;
            CalcFormula = lookup("Instructor".Name where("Code" = field("Instructor Code")));
            Editable = false;
        }
        field(7; Status; Option)
        {
            Caption = 'Status';
            OptionMembers = Planning,Registration,Finished,Cancelled;
            OptionCaption = 'Planning,Registration,Finished,Cancelled';
        }
        field(8; "Seminar Duration"; Decimal)
        {
            Caption = 'Seminar Duration';
            DecimalPlaces = 0 : 1;
        }
        field(9; "Minimum Participants"; Integer)
        {
            Caption = 'Minimum Participants';
        }
        field(10; "Maximum Participants"; Integer)
        {
            Caption = 'Maximum Participants';
        }
        field(11; "Seminar Room Code"; Code[20])
        {
            Caption = 'Seminar Room Code';
            TableRelation = "Seminar Room";
            trigger OnValidate()
            var
                SeminarRoom: Record "Seminar Room";
                SeminarRegistrationRoomCapaacityWarningMsg: Label 'The room capacity (%1) is less than the maximum number of participants (%2).';
            begin
                if SeminarRoom.Get("Seminar Room Code") then begin
                    if SeminarRoom."Maximum Participants" < "Maximum Participants" then
                        Message(SeminarRegistrationRoomCapaacityWarningMsg, SeminarRoom."Maximum Participants", "Maximum Participants");
                    "Seminar Room Name" := SeminarRoom.Name;
                    "Seminar Room Address" := SeminarRoom.Address;
                    "Seminar Room Address 2" := SeminarRoom."Address 2";
                    "Seminar Room Post Code" := SeminarRoom."Post Code";
                    "Seminar Room City" := SeminarRoom."City";
                    "Seminar Room Phone No." := SeminarRoom."Phone No.";
                end else begin
                    "Seminar Room Name" := '';
                    "Seminar Room Address" := '';
                    "Seminar Room Address 2" := '';
                    "Seminar Room Post Code" := '';
                    "Seminar Room City" := '';
                    "Seminar Room Phone No." := '';
                end;
            end;
        }
        field(12; "Seminar Room Name"; Text[50])
        {
            Caption = 'Seminar Room Name';
        }
        field(13; "Seminar Room Address"; Text[50])
        {
            Caption = 'Seminar Room Address';
        }
        field(14; "Seminar Room Address 2"; Text[50])
        {
            Caption = 'Seminar Room Address 2';
        }
        field(15; "Seminar Room Post Code"; Code[20])
        {
            Caption = 'Seminar Room Post Code';
            TableRelation = "Post Code";
        }
        field(16; "Seminar Room City"; Text[30])
        {
            Caption = 'Seminar Room City';
        }
        field(17; "Seminar Room Phone No."; Text[30])
        {
            Caption = 'Seminar Room Phone No';
        }
        field(18; "Posting Date"; Date)
        {
            Caption = 'Posting Date';
        }
        field(19; "Seminar Price"; Decimal)
        {
            Caption = 'Seminar Price';

            trigger OnValidate()
            var
                SeminarRegistrationLine: Record "Seminar Registration Line";
                SeminarRegistrationPriceUpdateQst: Label 'Do you want to update the seminar price?';
            begin
                if (Status <> Status::Cancelled) and ("Seminar Price" <> xrec."Seminar Price") then
                    if Confirm(SeminarRegistrationPriceUpdateQst) then begin
                        SeminarRegistrationLine.Reset();
                        SeminarRegistrationLine.SetRange("Seminar Registration No.", "No.");
                        SeminarRegistrationLine.SetRange(Registered, false);
                        if SeminarRegistrationLine.FindSet() then
                            repeat
                                SeminarRegistrationLine.Validate("Seminar Price", "Seminar Price");
                                SeminarRegistrationLine.Modify(true);
                            until SeminarRegistrationLine.Next() = 0;
                        CalcFields("Amount");
                    end;
            end;
        }
        field(20; Amount; Decimal)
        {
            Caption = 'Amount';
            FieldClass = FlowField;
            CalcFormula = sum("Seminar Registration Line".Amount where("Seminar Registration No." = field("No.")));
        }
    }

    keys
    {
        key(Key1; "No.")
        {
            Clustered = true;
        }
    }

    trigger OnInsert()
    begin
        "Posting Date" := WorkDate();
    end;

    trigger OnDelete()
    var
        SeminarRegistrationDeleteErr: Label 'You can only delete seminar registrations with status Planning or Cancelled.';
    begin
        if not (Status in [Status::Planning, Status::Cancelled]) then
            Error(SeminarRegistrationDeleteErr);
    end;

    trigger OnRename()
    var
        SeminarRegistrationRenameErr: Label 'You cannot rename a seminar registration.';
    begin
        Error(SeminarRegistrationRenameErr);
    end;
}