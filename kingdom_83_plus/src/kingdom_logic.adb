with Text_IO;
use Text_IO;

package body Kingdom_Logic is

   Max_Input          : constant Long_Integer := 1_000_000_000;
   Term_Years         : constant Integer := 10;
   Initial_Population : constant Long_Integer := 100;
   Initial_Grain      : constant Long_Integer := 2_800;
   Initial_Land       : constant Long_Integer := 1_000;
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

   type Parse_Status is (Valid_Number, Negative_Number, Malformed_Number);
   type Parse_Result is record
      Status : Parse_Status;
      Value  : Long_Integer;
   end record;

   package body Rules is
      procedure Advance_Random (Seed : in out Long_Integer) is
      begin
         Seed := (Rng_Multiplier * Seed) mod Rng_Modulus;
      end Advance_Random;

      procedure Random_Range
        (Seed  : in out Long_Integer;
         Low   : Long_Integer;
         High  : Long_Integer;
         Value : out Long_Integer)
      is
         Span : constant Long_Integer := High - Low + 1;
      begin
         Advance_Random (Seed);
         Value := Low + (Seed * Span) / Rng_Modulus;
      end Random_Range;

      function Seed_Needed (Amount : Long_Integer) return Long_Integer is
      begin
         return Amount / Seed_Divisor;
      end Seed_Needed;

      function Can_Afford
        (Grain  : Long_Integer;
         Price  : Long_Integer;
         Amount : Long_Integer) return Boolean
      is
      begin
         return Price > 0
           and then Amount >= 0
           and then Amount <= Grain / Price;
      end Can_Afford;

      function Can_Tend
        (Population : Long_Integer;
         Amount     : Long_Integer) return Boolean
      is
      begin
         return Population >= 0
           and then Amount >= 0
           and then Amount <= Acres_Per_Person * Population;
      end Can_Tend;

      function Starved_After_Feeding
        (Population  : Long_Integer;
         Feed_Amount : Long_Integer) return Long_Integer
      is
         Fed : Long_Integer := 0;
      begin
         if Population <= 0 then
            return 0;
         elsif Feed_Amount <= 0 then
            return Population;
         end if;
         Fed := Feed_Amount / Food_Per_Person;
         if Fed >= Population then
            return 0;
         end if;
         return Population - Fed;
      end Starved_After_Feeding;

      function Rats_Eaten
        (Grain    : Long_Integer;
         Rat_Roll : Long_Integer) return Long_Integer
      is
      begin
         if Grain <= 0 or else Rat_Roll <= 0 then
            return 0;
         elsif Rat_Roll mod 2 = 0 then
            return Grain / Rat_Roll;
         end if;
         return 0;
      end Rats_Eaten;

      function Year_Percent
        (Starved        : Long_Integer;
         Population_Ref : Long_Integer) return Long_Integer
      is
      begin
         if Population_Ref > 0 then
            return (100 * Starved) / Population_Ref;
         end if;
         return 0;
      end Year_Percent;

      function Is_Impeached
        (Starved        : Long_Integer;
         Population_Ref : Long_Integer) return Boolean
      is
      begin
         return 100 * Starved > Impeach_Percent * Population_Ref;
      end Is_Impeached;

      function Immigrants_For
        (Roll           : Long_Integer;
         Land           : Long_Integer;
         Grain          : Long_Integer;
         Population_Ref : Long_Integer) return Long_Integer
      is
      begin
         if Population_Ref <= 0 then
            return 0;
         end if;
         return
           (Roll * (20 * Land + Grain)) / (100 * Population_Ref) + 1;
      end Immigrants_For;

      function Plague_Survivors
        (Population : Long_Integer) return Long_Integer
      is
      begin
         if Population <= 0 then
            return 0;
         end if;
         return Population / 2;
      end Plague_Survivors;

      function Plague_Deaths
        (Population : Long_Integer) return Long_Integer
      is
      begin
         return Population - Plague_Survivors (Population);
      end Plague_Deaths;

      function Average_Starvation
        (Starvation_Sum : Long_Integer;
         Years_Played   : Long_Integer) return Long_Integer
      is
      begin
         if Years_Played > 0 then
            return Starvation_Sum / Years_Played;
         end if;
         return 0;
      end Average_Starvation;

      function Land_Per_Person
        (Land       : Long_Integer;
         Population : Long_Integer) return Long_Integer
      is
      begin
         if Population > 0 then
            return Land / Population;
         end if;
         return 0;
      end Land_Per_Person;
   end Rules;

   function Is_Blank (C : Character) return Boolean is
   begin
      return C = ' ' or else C = Character'Val (9) or else C = Character'Val (13);
   end Is_Blank;

   procedure Read_Line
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
            when Text_IO.End_Error =>
               null;
         end;
      end if;
   end Read_Line;

   function Parse (S : String) return Parse_Result is
      Result : Parse_Result := (Malformed_Number, 0);
      First  : Integer := S'First;
      Last   : Integer := S'Last;
      Digit  : Long_Integer;
      Total  : Long_Integer := 0;
      Is_Neg : Boolean := False;
      Huge   : Boolean := False;
   begin
      if S'Length = 0 then
         return Result;
      end if;
      while First <= Last and then Is_Blank (S (First)) loop
         First := First + 1;
      end loop;
      while Last >= First and then Is_Blank (S (Last)) loop
         Last := Last - 1;
      end loop;
      if First > Last then
         return Result;
      end if;

      if S (First) = '-' then
         Is_Neg := True;
         First := First + 1;
      elsif S (First) = '+' then
         First := First + 1;
      end if;
      if First > Last then
         return Result;
      end if;

      while First <= Last loop
         if S (First) < '0' or else S (First) > '9' then
            return Result;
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
         Result.Status := Negative_Number;
         Result.Value := 0;
      elsif Huge then
         Result.Status := Malformed_Number;
         Result.Value := 0;
      else
         Result.Status := Valid_Number;
         Result.Value := Total;
      end if;
      return Result;
   end Parse;

   function Read_Number (Prompt : String) return Long_Integer is
      Buffer    : String (1 .. Line_Max);
      Last      : Natural := 0;
      Too_Long  : Boolean := False;
      Parsed    : Parse_Result;
   begin
      loop
         Put (Prompt);
         Read_Line (Buffer, Last, Too_Long);
         if Too_Long or else Last = 0 then
            Put_Line ("HAMURABI:  I DO NOT UNDERSTAND THAT NUMBER.  TRY AGAIN.");
         else
            Parsed := Parse (Buffer (1 .. Last));
            case Parsed.Status is
               when Valid_Number =>
                  return Parsed.Value;
               when Negative_Number =>
                  Put_Line ("HAMURABI:  THAT NUMBER CANNOT BE NEGATIVE.  TRY AGAIN.");
               when Malformed_Number =>
                  Put_Line ("HAMURABI:  I DO NOT UNDERSTAND THAT NUMBER.  TRY AGAIN.");
            end case;
         end if;
      end loop;
   end Read_Number;

   procedure Random_Range
     (State : in out Game_State;
      Low   : Long_Integer;
      High  : Long_Integer;
      Value : out Long_Integer)
   is
   begin
      Rules.Random_Range (State.Seed, Low, High, Value);
   end Random_Range;

   procedure Initialize (State : in out Game_State) is
   begin
      State.Year := 1;
      State.Years_Played := 0;
      State.Population := Initial_Population;
      State.Population_Ref := Initial_Population;
      State.Grain := Initial_Grain;
      State.Land := Initial_Land;
      State.Yield := Initial_Yield;
      State.Rats_Ate := Initial_Rats;
      State.Land_Price := Min_Land_Price;
      State.Starved := 0;
      State.Immigrants := Initial_Immigrants;
      State.Plague_Deaths := 0;
      State.Total_Starved := 0;
      State.Starvation_Sum := 0;
      State.Seed := Initial_Seed;
      State.Outcome := Playing;
   end Initialize;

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
         Read_Line (Buffer, Last, Too_Long);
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

   procedure Show_Status (State : in Game_State) is
   begin
      New_Line;
      Put_Line ("HAMURABI:  I BEG TO REPORT TO YOU,");
      Put ("IN YEAR "); Int_IO.Put (Long_Integer (State.Year), 0);
      Put (", "); Int_IO.Put (State.Starved, 0);
      Put (" PEOPLE STARVED, "); Int_IO.Put (State.Immigrants, 0);
      Put_Line (" CAME TO THE CITY.");
      Put ("POPULATION IS NOW "); Int_IO.Put (State.Population, 0); New_Line;
      Put ("THE CITY NOW OWNS "); Int_IO.Put (State.Land, 0);
      Put_Line (" ACRES.");
      Put ("YOU HARVESTED "); Int_IO.Put (State.Yield, 0);
      Put_Line (" BUSHELS PER ACRE.");
      Put ("THE RATS ATE "); Int_IO.Put (State.Rats_Ate, 0);
      Put_Line (" BUSHELS.");
      Put ("YOU NOW HAVE "); Int_IO.Put (State.Grain, 0);
      Put_Line (" BUSHELS IN STORE.");
      New_Line;
   end Show_Status;

   procedure Buy_Land (State : in out Game_State; Bought : out Boolean) is
      Amount : Long_Integer := 0;
      Price  : Long_Integer := 0;
   begin
      Random_Range (State, Min_Land_Price, Max_Land_Price, Price);
      State.Land_Price := Price;
      Put ("LAND IS TRADING AT "); Int_IO.Put (Price, 0);
      Put_Line (" BUSHELS PER ACRE.");
      loop
         Amount := Read_Number ("HOW MANY ACRES DO YOU WISH TO BUY? ");
         if not Rules.Can_Afford (State.Grain, Price, Amount) then
            Put ("HAMURABI:  THINK AGAIN.  YOU HAVE ONLY ");
            Int_IO.Put (State.Grain, 0);
            Put_Line (" BUSHELS OF GRAIN.");
         else
            State.Land := State.Land + Amount;
            State.Grain := State.Grain - Amount * Price;
            Bought := Amount > 0;
            return;
         end if;
      end loop;
   end Buy_Land;

   procedure Sell_Land (State : in out Game_State) is
      Amount : Long_Integer := 0;
   begin
      if State.Land = 0 then
         return;
      end if;
      loop
         Amount := Read_Number ("HOW MANY ACRES DO YOU WISH TO SELL? ");
         if Amount > State.Land then
            Put ("HAMURABI:  THINK AGAIN.  YOU OWN ONLY ");
            Int_IO.Put (State.Land, 0);
            Put_Line (" ACRES.");
         else
            State.Land := State.Land - Amount;
            State.Grain := State.Grain + Amount * State.Land_Price;
            return;
         end if;
      end loop;
   end Sell_Land;

   procedure Feed_People (State : in out Game_State) is
      Amount : Long_Integer := 0;
   begin
      loop
         Amount := Read_Number
           ("HOW MANY BUSHELS DO YOU WISH TO FEED YOUR PEOPLE? ");
         if Amount > State.Grain then
            Put ("HAMURABI:  THINK AGAIN.  YOU HAVE ONLY ");
            Int_IO.Put (State.Grain, 0);
            Put_Line (" BUSHELS OF GRAIN.");
         else
            State.Grain := State.Grain - Amount;
            State.Starved :=
              Rules.Starved_After_Feeding (State.Population, Amount);
            State.Population_Ref := State.Population;
            return;
         end if;
      end loop;
   end Feed_People;

   procedure Plant_Seeds (State : in out Game_State) is
      Amount   : Long_Integer := 0;
      Needs    : Long_Integer := 0;
      New_Yield : Long_Integer := 0;
      Rat_Roll : Long_Integer := 0;
   begin
      loop
         Amount := Read_Number
           ("HOW MANY ACRES DO YOU WISH TO PLANT WITH SEED? ");
         Needs := Rules.Seed_Needed (Amount);
         if Amount > State.Land then
            Put ("HAMURABI:  THINK AGAIN.  YOU OWN ONLY ");
            Int_IO.Put (State.Land, 0);
            Put_Line (" ACRES.");
         elsif Needs > State.Grain then
            Put ("HAMURABI:  THINK AGAIN.  YOU HAVE ONLY ");
            Int_IO.Put (State.Grain, 0);
            Put_Line (" BUSHELS OF GRAIN.");
         elsif not Rules.Can_Tend (State.Population, Amount) then
            Put ("HAMURABI:  BUT YOU HAVE ONLY ");
            Int_IO.Put (State.Population, 0);
            Put_Line (" PEOPLE TO TEND THE FIELDS!");
         else
            State.Grain := State.Grain - Needs;
            Random_Range (State, Min_Yield, Max_Yield, New_Yield);
            State.Yield := New_Yield;
            Random_Range (State, 1, 5, Rat_Roll);
            State.Rats_Ate := Rules.Rats_Eaten (State.Grain, Rat_Roll);
            State.Grain := State.Grain - State.Rats_Ate
                           + Amount * State.Yield;
            return;
         end if;
      end loop;
   end Plant_Seeds;

   procedure Process_Events (State : in out Game_State) is
      Roll         : Long_Integer := 0;
      Plague_Roll  : Long_Integer := 0;
      Newcomers    : Long_Integer := 0;
      Survivors    : Long_Integer := 0;
      Year_Percent : Long_Integer := 0;
   begin
      Year_Percent := Rules.Year_Percent (State.Starved, State.Population_Ref);

      if Rules.Is_Impeached (State.Starved, State.Population_Ref) then
         State.Years_Played := State.Years_Played + 1;
         State.Total_Starved := State.Total_Starved + State.Starved;
         State.Starvation_Sum := State.Starvation_Sum + Year_Percent;
         if State.Starved >= State.Population_Ref then
            State.Population := 0;
         else
            State.Population := State.Population_Ref - State.Starved;
         end if;
         State.Outcome := Impeached;
         Put ("YOU STARVED "); Int_IO.Put (State.Starved, 0);
         Put_Line (" PEOPLE IN ONE YEAR!!!");
         Put_Line ("DUE TO THIS EXTREME MISMANAGEMENT YOU HAVE NOT ONLY");
         Put_Line ("BEEN IMPEACHED AND THROWN OUT OF OFFICE BUT YOU HAVE");
         Put_Line ("ALSO BEEN DECLARED PERSONA NON GRATA!!");
         return;
      end if;

      State.Years_Played := State.Years_Played + 1;
      State.Total_Starved := State.Total_Starved + State.Starved;
      State.Starvation_Sum := State.Starvation_Sum + Year_Percent;
      State.Population := State.Population_Ref - State.Starved;

      Random_Range (State, 1, 5, Roll);
      Newcomers := Rules.Immigrants_For
        (Roll, State.Land, State.Grain, State.Population_Ref);
      State.Immigrants := Newcomers;
      State.Population := State.Population + Newcomers;

      State.Plague_Deaths := 0;
      Random_Range (State, 1, 100, Plague_Roll);
      if Plague_Roll <= Plague_Percent then
         Survivors := Rules.Plague_Survivors (State.Population);
         State.Plague_Deaths := State.Population - Survivors;
         State.Population := Survivors;
         Put ("A HORRIBLE PLAGUE STRUCK!  ");
         Int_IO.Put (State.Plague_Deaths, 0);
         Put_Line (" PEOPLE DIED.");
      end if;

      if State.Year >= Term_Years then
         State.Outcome := Completed;
      else
         State.Year := State.Year + 1;
      end if;
   end Process_Events;

   function Is_Finished (State : in Game_State) return Boolean is
   begin
      return State.Outcome /= Playing;
   end Is_Finished;

   procedure Show_Final_Report (State : in Game_State) is
      Average         : Long_Integer := 0;
      Land_Per_Person : Long_Integer := 0;
   begin
      Average :=
        Rules.Average_Starvation (State.Starvation_Sum, State.Years_Played);
      Land_Per_Person :=
        Rules.Land_Per_Person (State.Land, State.Population);

      New_Line;
      Put ("IN YOUR "); Int_IO.Put (State.Years_Played, 0);
      Put ("-YEAR TERM OF OFFICE, "); Int_IO.Put (Average, 0);
      Put_Line (" PERCENT OF THE");
      Put_Line ("POPULATION STARVED PER YEAR ON THE AVERAGE, I.E. A TOTAL OF");
      Int_IO.Put (State.Total_Starved, 0);
      Put_Line (" PEOPLE DIED!!");
      Put_Line ("YOU STARTED WITH 10 ACRES PER PERSON AND ENDED WITH");
      Int_IO.Put (Land_Per_Person, 0);
      Put_Line (" ACRES PER PERSON.");
      New_Line;

      if State.Outcome = Completed then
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

end Kingdom_Logic;
