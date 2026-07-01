page 50017 RoleCenter
{
    PageType = RoleCenter;
    Caption = 'Role Center';


    layout
    {
    }


    actions
    {
        area(Sections)
        {
            group(List)
            {
                Caption = 'Lists';

                action(Seminars)
                {
                    ApplicationArea = All;
                    Caption = 'Seminars';
                    RunObject = page "Seminar List";
                }
                action(Instructors)
                {
                    ApplicationArea = All;
                    Caption = 'Instructors';
                    RunObject = page "Instructor List";
                }
                action(SeminarRoom)
                {
                    ApplicationArea = All;
                    Caption = 'Seminar Rooms';
                    RunObject = page "Seminar Room List";
                }
                action(SeminarRegistration)
                {
                    ApplicationArea = All;
                    Caption = 'Seminar Registration';
                    RunObject = page "Seminar Registration List";
                }
            }
        }
    }
}

profile "Seminar manager"
{
    Description = 'Seminar Manger';
    RoleCenter = RoleCenter;
}