with Text_IO;
use Text_IO;

procedure Kingdom is

   -- Normalized rules (see docs/hamurabi-basic.md)
   Max_Input          : constant Long_Integer := 1_000_000_000;
   Term_Years         : constant Integer := 10;
   Initial_Population : constant Long_Integer := 100;
   Initial_Grain      : constant Long_Integer := 2800;
   Initial_Land       : constant Long_Integer := 1000;
   Initial_Yield      : constant Long_Integer := 3;
   Initial_Rats       : constant Long_Integer := 200;
   Initial_Immigrants : constant Long_Integer := 5;
   Food_Per_Person    : constant Long_Integer := 20;
   Seed_Divisor       : constant Long_Integer := 2;
   Acres_Per_Person   : constant Long_Integer := 10;
   Min_Land_Price     : constant Long_Integer := 17;
   Max_Land_Price     : constant Long_Integer := 26;
   Min_Yield          : constant Long_Integer := 1;
   Max_Yield          : constant Long_Integer := 5;
   Plague_Percent     : constant Long_Integer := 15;
   Impeach_Percent    : constant Long_Integer := 45;
   Rng_Modulus        : constant Long_Integer := 2_147_483_647;
   Rng_Multiplier     : constant Long_Integer := 16_807;
   Initial_Seed       : constant Long_Integer := 12_345;
   Line_Max           : constant Integer := 256;

   package Int_IO is new Text_IO.Integer_IO (Long_Integer);

   type Outcome_Kind is (Playing, Completed, Impeached);
   type Parse_Result is (Ok, Negative_Number, Bad_Number);

   End_Of_Input : exception;

   -- Game state
   Year               : Integer := 1;
   Years_Played       : Long_Integer := 0;
   Population         : Long_Integer := Initial_Population;
   Population_Ref     : Long_Integer := Initial_Population;
   Grain              : Long_Integer := Initial_Grain;
   Land               : Long_Integer := Initial_Land;
   Yield              : Long_Integer := Initial_Yield;
   Rats_Ate           : Long_Integer := Initial_Rats;
   Land_Price         : Long_Integer := Min_Land_Price;
   Starved            : Long_Integer := 0;
   Immigrants         : Long_Integer := Initial_Immigrants;
   Plague_Deaths      : Long_Integer := 0;
   Total_Starved      : Long_Integer := 0;
   Starvation_Sum     : Long_Integer := 0;
   Seed               : Long_Integer := Initial_Seed;
   Outcome            : Outcome_Kind := Playing;
   Bought_Land        : Boolean := False;

   function Is_Space (C : Character) return Boolean is
   begin
      return C = ' ' or else C = Character'Val (9) or else C = Character'Val (13);
   end Is_Space;

   procedure Advance_Random is
   begin
      Seed := (Rng_Multiplier * Seed) mod Rng_Modulus;
   end Advance_Random;

   function Random_Range (Low, High : Long_Integer) return Long_Integer is
      Span : constant Long_Integer := High - Low + 1;
   begin
      Advance_Random;
      return Low + (Seed * Span) / Rng_Modulus;
   end Random_Range;

   procedure Read_Raw_Line
     (Line     : in out String;
      Last     : out Natural;
      Too_Long : out Boolean)
   is
      L : Natural := 0;
   begin
      if End_Of_File then
         raise End_Of_Input;
      end if;
      Too_Long := False;
      Get_Line (Line, L);
      Last := L;
      if L = Line'Last and then not End_Of_Line then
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
      Status : out Parse_Result)
   is
      I     : Integer := S'First;
      J     : Integer := S'Last;
      Digit : Long_Integer;
      Accum : Long_Integer := 0;
      Neg   : Boolean := False;
      Big   : Boolean := False;
   begin
      Value := 0;
      while I <= J and then Is_Space (S (I)) loop
         I := I + 1;
      end loop;
      while J >= I and then Is_Space (S (J)) loop
         J := J - 1;
      end loop;

      if I > J then
         Status := Bad_Number;
         return;
      end if;

      if S (I) = '-' then
         Neg := True;
         I := I + 1;
      elsif S (I) = '+' then
         I := I + 1;
      end if;

      if I > J then
         Status := Bad_Number;
         return;
      end if;

      while I <= J loop
         if S (I) < '0' or else S (I) > '9' then
            Status := Bad_Number;
            return;
         end if;
         if not Big then
            Digit := Long_Integer (Character'Pos (S (I)) - Character'Pos ('0'));
            if Accum > (Max_Input - Digit) / 10 then
               Big := True;
            else
               Accum := Accum * 10 + Digit;
            end if;
         end if;
         I := I + 1;
      end loop;

      if Neg then
         Value := 0;
         Status := Negative_Number;
      elsif Big then
         Value := 0;
         Status := Bad_Number;
      else
         Value := Accum;
         Status := Ok;
      end if;
   end Parse_Number;

   procedure Read_Number (Prompt : String; Value : out Long_Integer) is
      Buffer  : String (1 .. Line_Max);
      Last    : Natural := 0;
      Too_Long : Boolean := False;
      Parsed  : Long_Integer := 0;
      Status  : Parse_Result := Bad_Number;
   begin
      loop
         Put (Prompt);
         Read_Raw_Line (Buffer, Last, Too_Long);
         if Too_Long or else Last = 0 then
            Put_Line ("HAMURABI:  I DO NOT UNDERSTAND THAT NUMBER.  TRY AGAIN.");
         else
            Parse_Number (Buffer (1 .. Last), Parsed, Status);
            case Status is
               when Ok =>
                  Value := Parsed;
                  exit;
               when Negative_Number =>
                  Put_Line ("HAMURABI:  THAT NUMBER CANNOT BE NEGATIVE.  TRY AGAIN.");
               when Bad_Number =>
                  Put_Line ("HAMURABI:  I DO NOT UNDERSTAND THAT NUMBER.  TRY AGAIN.");
            end case;
         end if;
      end loop;
   end Read_Number;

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
            while I <= J and then Is_Space (Buffer (I)) loop
               I := I + 1;
            end loop;
            while J >= I and then Is_Space (Buffer (J)) loop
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

   procedure Show_Status is
   begin
      New_Line;
      Put_Line ("HAMURABI:  I BEG TO REPORT TO YOU,");
      Put ("IN YEAR "); Int_IO.Put (Long_Integer (Year), 0);
      Put (", "); Int_IO.Put (Starved, 0);
      Put (" PEOPLE STARVED, "); Int_IO.Put (Immigrants, 0);
      Put_Line (" CAME TO THE CITY.");
      Put ("POPULATION IS NOW "); Int_IO.Put (Population, 0); New_Line;
      Put ("THE CITY NOW OWNS "); Int_IO.Put (Land, 0); Put_Line (" ACRES.");
      Put ("YOU HARVESTED "); Int_IO.Put (Yield, 0);
      Put_Line (" BUSHELS PER ACRE.");
      Put ("THE RATS ATE "); Int_IO.Put (Rats_Ate, 0);
      Put_Line (" BUSHELS.");
      Put ("YOU NOW HAVE "); Int_IO.Put (Grain, 0);
      Put_Line (" BUSHELS IN STORE.");
      New_Line;
   end Show_Status;

   procedure Buy_Land (Bought : out Boolean) is
      Amount : Long_Integer := 0;
   begin
      Land_Price := Random_Range (Min_Land_Price, Max_Land_Price);
      Put ("LAND IS TRADING AT "); Int_IO.Put (Land_Price, 0);
      Put_Line (" BUSHELS PER ACRE.");
      loop
         Read_Number ("HOW MANY ACRES DO YOU WISH TO BUY? ", Amount);
         if Amount > Grain / Land_Price then
            Put ("HAMURABI:  THINK AGAIN.  YOU HAVE ONLY ");
            Int_IO.Put (Grain, 0);
            Put_Line (" BUSHELS OF GRAIN.");
         else
            Land := Land + Amount;
            Grain := Grain - Amount * Land_Price;
            Bought := Amount > 0;
            exit;
         end if;
      end loop;
   end Buy_Land;

   procedure Sell_Land is
      Amount : Long_Integer := 0;
   begin
      if Land = 0 then
         return;
      end if;
      loop
         Read_Number ("HOW MANY ACRES DO YOU WISH TO SELL? ", Amount);
         if Amount > Land then
            Put ("HAMURABI:  THINK AGAIN.  YOU OWN ONLY ");
            Int_IO.Put (Land, 0);
            Put_Line (" ACRES.");
         else
            Land := Land - Amount;
            Grain := Grain + Amount * Land_Price;
            exit;
         end if;
      end loop;
   end Sell_Land;

   procedure Feed_People is
      Amount : Long_Integer := 0;
      Fed    : Long_Integer := 0;
   begin
      loop
         Read_Number
           ("HOW MANY BUSHELS DO YOU WISH TO FEED YOUR PEOPLE? ", Amount);
         if Amount > Grain then
            Put ("HAMURABI:  THINK AGAIN.  YOU HAVE ONLY ");
            Int_IO.Put (Grain, 0);
            Put_Line (" BUSHELS OF GRAIN.");
         else
            Grain := Grain - Amount;
            Fed := Amount / Food_Per_Person;
            if Fed >= Population then
               Starved := 0;
            else
               Starved := Population - Fed;
            end if;
            Population_Ref := Population;
            exit;
         end if;
      end loop;
   end Feed_People;

   procedure Plant_Seeds is
      Amount   : Long_Integer := 0;
      Needs    : Long_Integer := 0;
      Rat_Roll : Long_Integer := 0;
   begin
      loop
         Read_Number
           ("HOW MANY ACRES DO YOU WISH TO PLANT WITH SEED? ", Amount);
         Needs := Amount / Seed_Divisor;
         if Amount > Land then
            Put ("HAMURABI:  THINK AGAIN.  YOU OWN ONLY ");
            Int_IO.Put (Land, 0);
            Put_Line (" ACRES.");
         elsif Needs > Grain then
            Put ("HAMURABI:  THINK AGAIN.  YOU HAVE ONLY ");
            Int_IO.Put (Grain, 0);
            Put_Line (" BUSHELS OF GRAIN.");
         elsif Amount > Acres_Per_Person * Population then
            Put ("HAMURABI:  BUT YOU HAVE ONLY ");
            Int_IO.Put (Population, 0);
            Put_Line (" PEOPLE TO TEND THE FIELDS!");
         else
            Grain := Grain - Needs;
            Yield := Random_Range (Min_Yield, Max_Yield);
            Rats_Ate := 0;
            Rat_Roll := Random_Range (1, 5);
            if Rat_Roll mod 2 = 0 then
               Rats_Ate := Grain / Rat_Roll;
            end if;
            Grain := Grain - Rats_Ate + Amount * Yield;
            exit;
         end if;
      end loop;
   end Plant_Seeds;

   procedure Process_Events is
      Roll          : Long_Integer := 0;
      Immigrants_In : Long_Integer := 0;
      Survivors     : Long_Integer := 0;
      Year_Percent  : Long_Integer := 0;
   begin
      if Population_Ref > 0 then
         Year_Percent := (100 * Starved) / Population_Ref;
      else
         Year_Percent := 0;
      end if;

      if 100 * Starved > Impeach_Percent * Population_Ref then
         Years_Played := Years_Played + 1;
         Total_Starved := Total_Starved + Starved;
         Starvation_Sum := Starvation_Sum + Year_Percent;
         if Starved >= Population_Ref then
            Population := 0;
         else
            Population := Population_Ref - Starved;
         end if;
         Outcome := Impeached;
         Put ("YOU STARVED "); Int_IO.Put (Starved, 0);
         Put_Line (" PEOPLE IN ONE YEAR!!!");
         Put_Line ("DUE TO THIS EXTREME MISMANAGEMENT YOU HAVE NOT ONLY");
         Put_Line ("BEEN IMPEACHED AND THROWN OUT OF OFFICE BUT YOU HAVE");
         Put_Line ("ALSO BEEN DECLARED PERSONA NON GRATA!!");
         return;
      end if;

      Years_Played := Years_Played + 1;
      Total_Starved := Total_Starved + Starved;
      Starvation_Sum := Starvation_Sum + Year_Percent;
      Population := Population_Ref - Starved;

      Roll := Random_Range (1, 5);
      if Population_Ref = 0 then
         Immigrants_In := 0;
      else
         Immigrants_In :=
           (Roll * (20 * Land + Grain)) / (100 * Population_Ref) + 1;
      end if;
      Immigrants := Immigrants_In;
      Population := Population + Immigrants_In;

      Plague_Deaths := 0;
      if Random_Range (1, 100) <= Plague_Percent then
         Survivors := Population / 2;
         Plague_Deaths := Population - Survivors;
         Population := Survivors;
         Put ("A HORRIBLE PLAGUE STRUCK!  ");
         Int_IO.Put (Plague_Deaths, 0);
         Put_Line (" PEOPLE DIED.");
      end if;

      if Year >= Term_Years then
         Outcome := Completed;
      else
         Year := Year + 1;
      end if;
   end Process_Events;

   procedure Show_Final_Report is
      Average          : Long_Integer := 0;
      Land_Per_Person  : Long_Integer := 0;
   begin
      if Years_Played > 0 then
         Average := Starvation_Sum / Years_Played;
      end if;
      if Population > 0 then
         Land_Per_Person := Land / Population;
      end if;

      New_Line;
      Put ("IN YOUR "); Int_IO.Put (Years_Played, 0);
      Put ("-YEAR TERM OF OFFICE, "); Int_IO.Put (Average, 0);
      Put_Line (" PERCENT OF THE");
      Put_Line ("POPULATION STARVED PER YEAR ON THE AVERAGE, I.E. A TOTAL OF");
      Int_IO.Put (Total_Starved, 0);
      Put_Line (" PEOPLE DIED!!");
      Put_Line ("YOU STARTED WITH 10 ACRES PER PERSON AND ENDED WITH");
      Int_IO.Put (Land_Per_Person, 0);
      Put_Line (" ACRES PER PERSON.");
      New_Line;

      if Outcome = Completed then
         if Average > 33 or else Land_Per_Person < 7 then
            Put_Line ("DUE TO THIS EXTREME MISMANAGEMENT YOU HAVE NOT ONLY");
            Put_Line ("BEEN IMPEACHED AND THROWN OUT OF OFFICE BUT YOU HAVE");
            Put_Line ("ALSO BEEN DECLARED A NATIONAL FINK!!!!");
         elsif Average > 10 or else Land_Per_Person < 9 then
            Put_Line ("YOUR HEAVY-HANDED PERFORMANCE SMACKS OF NERO AND IVAN IV.");
            Put_Line ("THE PEOPLE (REMAINING) FIND YOU AN UNPLEASANT RULER, AND,");
            Put_Line ("FRANKLY, HATE YOUR GUTS!!");
         elsif Average > 3 or else Land_Per_Person < 10 then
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

   if Ask_For_Instructions then
      Show_Instructions;
   end if;

   while Outcome = Playing loop
      Show_Status;
      Buy_Land (Bought_Land);
      if not Bought_Land then
         Sell_Land;
      end if;
      Feed_People;
      Plant_Seeds;
      Process_Events;
   end loop;

   Show_Final_Report;

exception
   when End_Of_Input =>
      New_Line;
      Put_Line ("HAMURABI:  END OF INPUT.  GOODBYE.");
end Kingdom;
