with Text_IO;
with Kingdom_Logic;

procedure Kingdom is
   use Text_IO;
   use Kingdom_Logic;

   Game         : Game_State;
   Bought       : Boolean := False;
begin
   Put_Line ("HAMURABI");
   Put_Line ("CREATIVE COMPUTING  MORRISTOWN, NEW JERSEY");
   New_Line;
   Put_Line ("TRY YOUR HAND AT GOVERNING ANCIENT SUMERIA");
   Put_Line ("FOR A TEN-YEAR TERM OF OFFICE.");
   New_Line;

   Initialize (Game);

   if Ask_For_Instructions then
      Show_Instructions;
   end if;

   while not Is_Finished (Game) loop
      Show_Status (Game);
      Buy_Land (Game, Bought);
      if not Bought then
         Sell_Land (Game);
      end if;
      Feed_People (Game);
      Plant_Seeds (Game);
      Process_Events (Game);
   end loop;

   Show_Final_Report (Game);

exception
   when End_Of_Input =>
      New_Line;
      Put_Line ("HAMURABI:  END OF INPUT.  GOODBYE.");
end Kingdom;
