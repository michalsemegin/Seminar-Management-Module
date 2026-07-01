xmlport 50010 "Seminar Registration Export"
{
    Caption = 'Seminar Registration Export';
    Direction = Export;
    Format = XML;
    UseRequestPage = true;

    schema
    {
        textelement(Seminar_registration_participant_list)
        {
            tableelement(SeminarRegistrationHeader; "Seminar Registration Header")
            {
                XmlName = 'Seminar';
                SourceTableView = sorting("No.");
                CalcFields = "Instructor Name";
                fieldelement(Registration_no; SeminarRegistrationHeader."No.") { }
                fieldelement(Seminar_code; SeminarRegistrationHeader."Seminar Code") { }
                fieldelement(Seminar_name; SeminarRegistrationHeader."Seminar Name") { }
                fieldelement(Starting_date; SeminarRegistrationHeader."Starting Date") { }
                fieldelement(Seminar_duration; SeminarRegistrationHeader."Seminar Duration") { }
                fieldelement(Instructor_name; SeminarRegistrationHeader."Instructor Name") { }
                fieldelement(Room_name; SeminarRegistrationHeader."Seminar Room Name") { }
                tableelement(SeminarRegistrationLine; "Seminar Registration Line")
                {
                    XmlName = 'Participant';
                    MinOccurs = Zero;
                    LinkTable = SeminarRegistrationHeader;
                    LinkFields = "Seminar Registration No." = FIELD("No.");
                    CalcFields = "Participant Name";

                    fieldelement(Customer_No; SeminarRegistrationLine."Bill-to Customer No.") { }
                    textelement(Customer_Name) { }
                    fieldelement(Contact_No; SeminarRegistrationLine."Participant Contact No.") { }
                    fieldelement(Participant_Name; SeminarRegistrationLine."Participant Name") { }

                    trigger OnAfterGetRecord()
                    var
                        Customer: Record Customer;
                    begin
                        if Customer.Get(SeminarRegistrationLine."Bill-to Customer No.") then begin
                            Customer_Name := Customer.Name;
                        end else
                            Customer_Name := '';
                    end;
                }
            }
        }
    }

    requestpage
    {
        layout
        {
        }
    }
}
