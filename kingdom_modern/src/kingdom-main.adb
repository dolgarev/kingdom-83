with Ada.Text_IO;
with Ada.Long_Integer_Text_IO;
with Kingdom.Logic;

procedure Kingdom.Main is
   use Ada.Text_IO;
   use Kingdom.Logic;
   use type Kingdom.Logic.Outcome_Kind;
   package LIO renames Ada.Long_Integer_Text_IO;

   Line_Max : constant := 256;
   End_Of_Input : exception;

   type Number_Status is (Valid_Number, Negative_Number, Bad_Number);

   procedure Put_Number (Value : Long_Integer) is
   begin
      LIO.Put (Value, Width => 0);
   end Put_Number;

   function Is_Blank (C : Character) return Boolean is
   begin
      return C = ' ' or else C = Character'Val (9) or else C = Character'Val (13);
   end Is_Blank;

   procedure Read_Raw_Line
     (Line     : in out String;
      Last     : out Natural;
      Too_Long : out Boolean)
   is
      Count : Natural := 0;
   begin
      if End_Of_File then
         raise End_Of_Input;
      end if;
      Too_Long := False;
      Get_Line (Line, Count);
      Last := Count;
      if Count = Line'Last and then not End_Of_Line then
         Too_Long := True;
         begin
            Skip_Line;
         exception
            when End_Error =>
               null;
         end;
      end if;
   end Read_Raw_Line;

   procedure Parse_Number
     (S      : String;
      Value  : out Long_Integer;
      Status : out Number_Status)
   is
      First  : Integer := S'First;
      Last   : Integer := S'Last;
      Digit  : Long_Integer := 0;
      Total  : Long_Integer := 0;
      Is_Neg : Boolean := False;
      Huge   : Boolean := False;
   begin
      Value := 0;
      if S'Length = 0 then
         Status := Bad_Number;
         return;
      end if;
      while First <= Last and then Is_Blank (S (First)) loop
         First := First + 1;
      end loop;
      while Last >= First and then Is_Blank (S (Last)) loop
         Last := Last - 1;
      end loop;
      if First > Last then
         Status := Bad_Number;
         return;
      end if;
      if S (First) = '-' then
         Is_Neg := True;
         First := First + 1;
      elsif S (First) = '+' then
         First := First + 1;
      end if;
      if First > Last then
         Status := Bad_Number;
         return;
      end if;
      while First <= Last loop
         if S (First) < '0' or else S (First) > '9' then
            Status := Bad_Number;
            return;
         end if;
         if not Huge then
            Digit := Long_Integer (Character'Pos (S (First)) - Character'Pos ('0'));
            if Total > (Max_Input - Digit) / 10 then
               Huge := True;
            else
               Total := Total * 10 + Digit;
            end if;
         end if;
         First := First + 1;
      end loop;
      if Is_Neg then
         Status := Negative_Number;
      elsif Huge then
         Status := Bad_Number;
      else
         Status := Valid_Number;
         Value := Total;
      end if;
   end Parse_Number;

   function Read_Number (Prompt : String) return Long_Integer is
      Buffer   : String (1 .. Line_Max);
      Last     : Natural := 0;
      Too_Long : Boolean := False;
      Value    : Long_Integer := 0;
      Status   : Number_Status := Bad_Number;
   begin
      loop
         Put (Prompt);
         Read_Raw_Line (Buffer, Last, Too_Long);
         if Too_Long or else Last = 0 then
            Put_Line ("HAMURABI:  I DO NOT UNDERSTAND THAT NUMBER.  TRY AGAIN.");
         else
            Parse_Number (Buffer (1 .. Last), Value, Status);
            case Status is
               when Valid_Number =>
                  return Value;
               when Negative_Number =>
                  Put_Line ("HAMURABI:  THAT NUMBER CANNOT BE NEGATIVE.  TRY AGAIN.");
               when Bad_Number =>
                  Put_Line ("HAMURABI:  I DO NOT UNDERSTAND THAT NUMBER.  TRY AGAIN.");
            end case;
         end if;
      end loop;
   end Read_Number;

   function Ask_For_Instructions return Boolean is
      Buffer   : String (1 .. Line_Max);
      Last     : Natural := 0;
      Too_Long : Boolean := False;
      I        : Integer := 1;
      J        : Integer := 0;
      C        : Character := ' ';

      function Up (Ch : Character) return Character is
      begin
         if Ch >= 'a' and then Ch <= 'z' then
            return Character'Val (Character'Pos (Ch) - 32);
         end if;
         return Ch;
      end Up;
   begin
      loop
         Put ("WISH TO READ THE INSTRUCTIONS? (Y/N) ");
         Read_Raw_Line (Buffer, Last, Too_Long);
         I := 1;
         J := 0;
         if not Too_Long and then Last >= 1 then
            J := Last;
            while I <= J and then Is_Blank (Buffer (I)) loop
               I := I + 1;
            end loop;
            while J >= I and then Is_Blank (Buffer (J)) loop
               J := J - 1;
            end loop;
         end if;
         if I <= J then
            C := Up (Buffer (I));
            if J = I and then C = 'Y' then
               return True;
            elsif J = I + 2 and then C = 'Y'
              and then Up (Buffer (I + 1)) = 'E'
              and then Up (Buffer (I + 2)) = 'S'
            then
               return True;
            elsif J = I and then C = 'N' then
               return False;
            elsif J = I + 1 and then C = 'N'
              and then Up (Buffer (I + 1)) = 'O'
            then
               return False;
            end if;
         end if;
         Put_Line ("HAMURABI:  PLEASE ANSWER Y OR N.");
      end loop;
   end Ask_For_Instructions;

   procedure Show_Instructions is
   begin
      New_Line;
      Put_Line ("CONGRATULATIONS! YOU ARE THE NEW RULER OF THE ANCIENT");
      Put_Line ("CITY-STATE OF SUMERIA. YOUR GOAL IS TO RULE FOR 10 YEARS.");
      Put_Line ("EACH YEAR YOU MUST DECIDE HOW MUCH LAND TO BUY OR SELL,");
      Put_Line ("HOW MUCH GRAIN TO FEED YOUR PEOPLE, AND HOW MUCH TO PLANT.");
      New_Line;
      Put_Line ("1. LAND COSTS 17-26 BUSHELS PER ACRE.");
      Put_Line ("2. EACH PERSON NEEDS 20 BUSHELS PER YEAR TO SURVIVE.");
      Put_Line ("3. ONE BUSHEL OF GRAIN PLANTS 2 ACRES OF LAND.");
      Put_Line ("4. ONE PERSON CAN TEND AT MOST 10 ACRES OF LAND.");
      Put_Line ("5. HARVEST YIELD IS 1-5 BUSHELS PER ACRE.");
      Put_Line ("6. RATS MAY EAT SOME OF YOUR GRAIN.");
      Put_Line ("7. A PLAGUE MAY STRIKE, KILLING HALF THE POPULATION.");
      New_Line;
      Put_Line ("IF MORE THAN 45% OF THE PEOPLE STARVE IN ONE YEAR,");
      Put_Line ("YOU WILL BE IMPEACHED! GOOD LUCK.");
      New_Line;
   end Show_Instructions;

   procedure Show_Status (State : Game_State) is
   begin
      New_Line;
      Put_Line ("HAMURABI:  I BEG TO REPORT TO YOU,");
      Put ("IN YEAR "); Put_Number (State.Year);
      Put (", "); Put_Number (State.Starved);
      Put (" PEOPLE STARVED, "); Put_Number (State.Immigrants);
      Put_Line (" CAME TO THE CITY.");
      Put ("POPULATION IS NOW "); Put_Number (State.Population); New_Line;
      Put ("THE CITY NOW OWNS "); Put_Number (State.Land);
      Put_Line (" ACRES.");
      Put ("YOU HARVESTED "); Put_Number (State.Yield);
      Put_Line (" BUSHELS PER ACRE.");
      Put ("THE RATS ATE "); Put_Number (State.Rats_Ate);
      Put_Line (" BUSHELS.");
      Put ("YOU NOW HAVE "); Put_Number (State.Grain);
      Put_Line (" BUSHELS IN STORE.");
      New_Line;
   end Show_Status;

   Game : Game_State;
   Bought : Boolean := False;

   procedure Buy_Phase is
      Amount : Long_Integer := 0;
   begin
      Prepare_Land_Price (Game);
      Put ("LAND IS TRADING AT "); Put_Number (Game.Land_Price);
      Put_Line (" BUSHELS PER ACRE.");
      loop
         Amount := Read_Number ("HOW MANY ACRES DO YOU WISH TO BUY? ");
         if not Can_Afford_Land (Game, Amount) then
            Put ("HAMURABI:  THINK AGAIN.  YOU HAVE ONLY ");
            Put_Number (Game.Grain);
            Put_Line (" BUSHELS OF GRAIN.");
         else
            Buy_Land (Game, Amount);
            Bought := Amount > 0;
            return;
         end if;
      end loop;
   end Buy_Phase;

   procedure Sell_Phase is
      Amount : Long_Integer := 0;
   begin
      if Game.Land = 0 then
         return;
      end if;
      loop
         Amount := Read_Number ("HOW MANY ACRES DO YOU WISH TO SELL? ");
         if not Has_Enough_Land (Game, Amount) then
            Put ("HAMURABI:  THINK AGAIN.  YOU OWN ONLY ");
            Put_Number (Game.Land);
            Put_Line (" ACRES.");
         else
            Sell_Land (Game, Amount);
            return;
         end if;
      end loop;
   end Sell_Phase;

   procedure Feed_Phase is
      Amount : Long_Integer := 0;
   begin
      loop
         Amount := Read_Number
           ("HOW MANY BUSHELS DO YOU WISH TO FEED YOUR PEOPLE? ");
         if not Has_Enough_Grain (Game, Amount) then
            Put ("HAMURABI:  THINK AGAIN.  YOU HAVE ONLY ");
            Put_Number (Game.Grain);
            Put_Line (" BUSHELS OF GRAIN.");
         else
            Feed_People (Game, Amount);
            return;
         end if;
      end loop;
   end Feed_Phase;

   procedure Plant_Phase is
      Amount : Long_Integer := 0;
   begin
      loop
         Amount := Read_Number
           ("HOW MANY ACRES DO YOU WISH TO PLANT WITH SEED? ");
         if not Has_Enough_Land (Game, Amount) then
            Put ("HAMURABI:  THINK AGAIN.  YOU OWN ONLY ");
            Put_Number (Game.Land);
            Put_Line (" ACRES.");
         elsif not Has_Enough_Grain (Game, Amount / Seed_Divisor) then
            Put ("HAMURABI:  THINK AGAIN.  YOU HAVE ONLY ");
            Put_Number (Game.Grain);
            Put_Line (" BUSHELS OF GRAIN.");
         elsif not Has_Enough_People (Game, Amount) then
            Put ("HAMURABI:  BUT YOU HAVE ONLY ");
            Put_Number (Game.Population);
            Put_Line (" PEOPLE TO TEND THE FIELDS!");
         else
            Plant_Seeds (Game, Amount);
            return;
         end if;
      end loop;
   end Plant_Phase;

   procedure Process_Year_Events is
   begin
      Process_Events (Game);
      if Game.Outcome = Impeached then
         Put ("YOU STARVED "); Put_Number (Game.Starved);
         Put_Line (" PEOPLE IN ONE YEAR!!!");
         Put_Line ("DUE TO THIS EXTREME MISMANAGEMENT YOU HAVE NOT ONLY");
         Put_Line ("BEEN IMPEACHED AND THROWN OUT OF OFFICE BUT YOU HAVE");
         Put_Line ("ALSO BEEN DECLARED PERSONA NON GRATA!!");
      elsif Game.Plague_Struck then
         Put ("A HORRIBLE PLAGUE STRUCK!  ");
         Put_Number (Game.Plague_Deaths);
         Put_Line (" PEOPLE DIED.");
      end if;
   end Process_Year_Events;

   procedure Show_Final_Report (State : Game_State) is
      Avg        : constant Long_Integer := Average_Starvation (State);
      Land_Ratio : constant Long_Integer := Land_Per_Person (State);
   begin
      New_Line;
      Put ("IN YOUR "); Put_Number (State.Years_Played);
      Put ("-YEAR TERM OF OFFICE, "); Put_Number (Avg);
      Put_Line (" PERCENT OF THE");
      Put_Line ("POPULATION STARVED PER YEAR ON THE AVERAGE, I.E. A TOTAL OF");
      Put_Number (State.Total_Starved);
      Put_Line (" PEOPLE DIED!!");
      Put_Line ("YOU STARTED WITH 10 ACRES PER PERSON AND ENDED WITH");
      Put_Number (Land_Ratio);
      Put_Line (" ACRES PER PERSON.");
      New_Line;

      if State.Outcome = Completed then
         if Avg > 33 or else Land_Ratio < 7 then
            Put_Line ("DUE TO THIS EXTREME MISMANAGEMENT YOU HAVE NOT ONLY");
            Put_Line ("BEEN IMPEACHED AND THROWN OUT OF OFFICE BUT YOU HAVE");
            Put_Line ("ALSO BEEN DECLARED A NATIONAL FINK!!!!");
         elsif Avg > 10 or else Land_Ratio < 9 then
            Put_Line ("YOUR HEAVY-HANDED PERFORMANCE SMACKS OF NERO AND IVAN IV.");
            Put_Line ("THE PEOPLE (REMAINING) FIND YOU AN UNPLEASANT RULER, AND,");
            Put_Line ("FRANKLY, HATE YOUR GUTS!!");
         elsif Avg > 3 or else Land_Ratio < 10 then
            Put_Line ("YOUR PERFORMANCE COULD HAVE BEEN SOMEWHAT BETTER, BUT");
            Put_Line ("REALLY WASN'T TOO BAD AT ALL. SOME PEOPLE WOULD DEARLY");
            Put_Line ("LIKE TO SEE YOU ASSASSINATED BUT WE ALL HAVE OUR");
            Put_Line ("TRIVIAL PROBLEMS.");
         else
            Put_Line ("A FANTASTIC PERFORMANCE!!! CHARLEMANGE, DISRAELI, AND");
            Put_Line ("JEFFERSON COMBINED COULD NOT HAVE DONE BETTER!");
         end if;
         New_Line;
      end if;

      Put_Line ("SO LONG FOR NOW.");
   end Show_Final_Report;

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
      Buy_Phase;
      if not Bought then
         Sell_Phase;
      end if;
      Feed_Phase;
      Plant_Phase;
      Process_Year_Events;
   end loop;

   Show_Final_Report (Game);

exception
   when End_Of_Input =>
      New_Line;
      Put_Line ("HAMURABI:  END OF INPUT.  GOODBYE.");
end Kingdom.Main;
