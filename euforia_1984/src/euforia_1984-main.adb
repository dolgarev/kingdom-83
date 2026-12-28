with Ada.Calendar;
with Ada.Characters.Handling;
with Ada.Command_Line;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO.Unbounded_IO;
with Euforia_1984.Logic;
with Euforia_1984.RNG;

procedure Euforia_1984.Main is
   use Ada.Text_IO;
   use Euforia_1984.Logic;

   package CL renames Ada.Command_Line;
   package RNG renames Euforia_1984.RNG;
   package UIO renames Ada.Text_IO.Unbounded_IO;
   package US renames Ada.Strings.Unbounded;

   End_Of_Input : exception;

   Has_Fixed_Seed : Boolean := False;
   Fixed_Seed     : Long_Integer := RNG.Initial_Seed;
   Seed_Counter   : Long_Integer := 0;

   function Img (Value : Long_Integer) return String is
      Raw : constant String := Long_Integer'Image (Value);
   begin
      if Raw'Length > 0 and then Raw (Raw'First) = ' ' then
         return Raw (Raw'First + 1 .. Raw'Last);
      end if;
      return Raw;
   end Img;

   procedure Parse_Bounded_Number
     (Text  : String;
      High  : Long_Integer;
      Value : out Long_Integer;
      Valid : out Boolean)
   is
      Trimmed : constant String :=
        Ada.Strings.Fixed.Trim (Text, Ada.Strings.Both);
      Start   : Positive := Trimmed'First;
      Acc     : Long_Integer := 0;
      Digit   : Long_Integer;
   begin
      Value := 0;
      Valid := False;
      if Trimmed'Length = 0 then
         return;
      end if;
      if Trimmed (Start) = '+' then
         if Start = Trimmed'Last then
            return;
         end if;
         Start := Start + 1;
      end if;
      for I in Start .. Trimmed'Last loop
         if Trimmed (I) not in '0' .. '9' then
            return;
         end if;
         Digit := Long_Integer
           (Character'Pos (Trimmed (I)) - Character'Pos ('0'));
         if Acc > (High - Digit) / 10 then
            return;
         end if;
         Acc := Acc * 10 + Digit;
      end loop;
      if Acc <= High then
         Value := Acc;
         Valid := True;
      end if;
   end Parse_Bounded_Number;

   function Read_Line return String is
      Line : US.Unbounded_String;
   begin
      if End_Of_File (Standard_Input) then
         raise End_Of_Input;
      end if;
      begin
         UIO.Get_Line (Standard_Input, Line);
         return US.To_String (Line);
      exception
         when Ada.Text_IO.End_Error =>
            raise End_Of_Input;
      end;
   end Read_Line;

   function Ask_Number
     (Prompt : String;
      Low    : Long_Integer;
      High   : Long_Integer) return Long_Integer
   is
      Value : Long_Integer;
      Valid : Boolean;
   begin
      loop
         Put (Prompt & " (" & Img (Low) & ".." & Img (High) & "): ");
         Parse_Bounded_Number (Read_Line, High, Value, Valid);
         if Valid and then Value >= Low then
            return Value;
         end if;
         Put_Line
           ("Invalid value. Please enter an integer in "
            & Img (Low) & ".." & Img (High) & ".");
      end loop;
   end Ask_Number;

   function Ask_Yes_No (Prompt : String) return Boolean is
   begin
      loop
         Put (Prompt & " (0/1): ");
         declare
            Answer : constant String :=
              Ada.Characters.Handling.To_Lower
                (Ada.Strings.Fixed.Trim (Read_Line, Ada.Strings.Both));
         begin
            if Answer = "1" or else Answer = "y" or else Answer = "yes" then
               return True;
            elsif Answer = "0" or else Answer = "n"
              or else Answer = "no"
            then
               return False;
            end if;
         end;
         Put_Line ("Please answer yes or no (1/0).");
      end loop;
   end Ask_Yes_No;

   procedure Parse_Arguments (Valid : out Boolean) is
      Count : constant Natural := CL.Argument_Count;
      Value : Long_Integer;
      Ok    : Boolean;
   begin
      Valid := True;
      if Count = 0 then
         return;
      elsif Count = 2 and then CL.Argument (1) = "--seed" then
         Parse_Bounded_Number
           (CL.Argument (2), RNG.Modulus - 1, Value, Ok);
         if Ok and then RNG.Is_Valid_Seed (Value) then
            Has_Fixed_Seed := True;
            Fixed_Seed := Value;
         else
            Valid := False;
            Put_Line
              (Standard_Error,
               "Error: --seed requires an integer in 1.."
               & Img (RNG.Modulus - 1) & ".");
         end if;
      else
         Valid := False;
         Put_Line
           (Standard_Error, "Usage: euforia-1984 [--seed N]");
      end if;
   end Parse_Arguments;

   function Choose_Seed return Long_Integer is
      Now : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Y   : Ada.Calendar.Year_Number;
      M   : Ada.Calendar.Month_Number;
      D   : Ada.Calendar.Day_Number;
      Sec : Ada.Calendar.Day_Duration;
      Raw : Long_Integer;
   begin
      if Has_Fixed_Seed then
         return Fixed_Seed;
      end if;
      Ada.Calendar.Split (Now, Y, M, D, Sec);
      Seed_Counter := Seed_Counter + 1;
      Raw := Long_Integer (Y) * 10_000_000
        + Long_Integer (M) * 100_000
        + Long_Integer (D) * 1_000
        + Long_Integer (Sec * 10.0)
        + Seed_Counter * 104_729;
      if Raw < 0 then
         Raw := -Raw;
      end if;
      return (Raw mod (RNG.Modulus - 1)) + 1;
   end Choose_Seed;

   procedure Display_Status (State : Game_State) is
   begin
      Put_Line ("=== Year " & Img (State.Year) & " ===");
      Put_Line ("Population: " & Img (State.Population));
      Put_Line ("Land: " & Img (State.Land) & " acres");
      Put_Line ("Grain: " & Img (State.Grain) & " bushels");
   end Display_Status;

   procedure Show_Help is
   begin
      New_Line;
      Put_Line ("Kingdom of Euphoria - 1984 BASIC variant - Help");
      Put_Line
        ("Rule until the people emigrate, depose you, or mercenaries seize power.");
      Put_Line
        ("Each person needs 40 bushels of grain per year; feed them well.");
      Put_Line
        ("You may buy land, or sell land but never the last acre.");
      Put_Line
        ("Sow up to 10 acres per person at 1 bushel per acre; harvest is usually 5-8 bushels per acre.");
      Put_Line
        ("Locusts, rats, epidemics, and war can reduce your harvest and population.");
      Put_Line
        ("Unrest at 85 deposes you; at 100 you are executed. The yearly rating is 85 minus unrest.");
      New_Line;
   end Show_Help;

   procedure Show_Report (State : Game_State) is
   begin
      New_Line;
      Put_Line ("=== Year " & Img (State.Year) & " report ===");
      if State.Births > 0 then
         Put_Line ("  Births: " & Img (State.Births));
      end if;
      if State.Old_Age_Deaths > 0 then
         Put_Line ("  Old-age deaths: " & Img (State.Old_Age_Deaths));
      end if;
      if State.Famine_Deaths > 0 then
         Put_Line ("  Famine deaths: " & Img (State.Famine_Deaths));
      end if;
      if State.Disease_Deaths > 0 then
         Put_Line ("  Disease deaths: " & Img (State.Disease_Deaths));
      end if;
      if State.War_Deaths > 0 then
         Put_Line ("  War deaths: " & Img (State.War_Deaths));
      end if;
      if State.Robbery_Deaths > 0 then
         Put_Line ("  Robbery deaths: " & Img (State.Robbery_Deaths));
      end if;
      if State.Land_Bought > 0 then
         Put_Line ("  Land bought: " & Img (State.Land_Bought) & " acres");
      end if;
      if State.Land_Sold > 0 then
         Put_Line ("  Land sold: " & Img (State.Land_Sold) & " acres");
      end if;
      if State.Land_War_Change > 0 then
         Put_Line
           ("  Land gained in war: " & Img (State.Land_War_Change)
            & " acres");
      elsif State.Land_War_Change < 0 then
         Put_Line
           ("  Land lost in war: " & Img (-State.Land_War_Change)
            & " acres");
      end if;
      if State.Grain_Land_Paid > 0 then
         Put_Line
           ("  Grain paid for land: " & Img (State.Grain_Land_Paid)
            & " bushels");
      end if;
      if State.Grain_Land_Received > 0 then
         Put_Line
           ("  Grain received for land: "
            & Img (State.Grain_Land_Received) & " bushels");
      end if;
      Put_Line
        ("  Harvest: yield " & Img (State.Harvest_Yield)
         & " bushels/acre, total " & Img (State.Harvest_Amount)
         & " bushels");
      if State.Locust_Occurred then
         Put_Line ("  Locusts reduced the harvest.");
      end if;
      Put_Line
        ("  Grain used for food: " & Img (State.Food_Used) & " bushels");
      Put_Line
        ("  Grain used for seed: " & Img (State.Seed_Used) & " bushels");
      if State.Mercenary_Payment > 0 then
         Put_Line
           ("  Mercenaries paid: " & Img (State.Mercenary_Payment)
            & " bushels");
      end if;
      if State.Grain_War_Change > 0 then
         Put_Line
           ("  Grain gained in war: " & Img (State.Grain_War_Change)
            & " bushels");
      elsif State.Grain_War_Change < 0 then
         Put_Line
           ("  Grain lost in war: " & Img (-State.Grain_War_Change)
            & " bushels");
      end if;
      if State.Grain_Robbery_Loss > 0 then
         Put_Line
           ("  Grain looted: " & Img (State.Grain_Robbery_Loss)
            & " bushels");
      end if;
      if State.Rats_Loss > 0 then
         Put_Line
           ("  Rats ate: " & Img (State.Rats_Loss) & " bushels");
      end if;
      Put_Line ("  Final population: " & Img (State.Population));
      Put_Line ("  Final land: " & Img (State.Land) & " acres");
      Put_Line ("  Final grain: " & Img (State.Grain) & " bushels");
      Put_Line ("  Unrest: " & Img (State.Unrest));
      Put_Line ("  Rating: " & Img (State.Rating));
   end Show_Report;

   procedure Run_Land_Market (State : in out Game_State; Price : Long_Integer) is
      Quantity : Long_Integer;
      Adjusted : Long_Integer;
      Before   : Long_Integer;
      Received : Long_Integer;
      Bought   : Boolean := False;
   begin
      loop
         Quantity := Ask_Number ("Acres to buy", 0, Max_Resource);
         if Can_Buy_Land (State, Price, Quantity) then
            exit;
         end if;
         Put_Line
           ("You do not have enough grain or land room for that purchase.");
      end loop;

      if Quantity > 0 then
         Buy_Land (State, Price, Quantity);
         Put_Line
           ("Bought " & Img (Quantity) & " acres for "
            & Img (Quantity * Price) & " bushels.");
         Bought := True;
      end if;

      if Bought then
         return;
      end if;

      loop
         Quantity := Ask_Number ("Acres to sell", 0, Max_Resource);
         if Quantity = 0 then
            exit;
         elsif Quantity > State.Land then
            Put_Line ("You do not have that much land.");
         elsif Quantity = State.Land then
            Put_Line ("A king without land is not a king!");
         else
            exit;
         end if;
      end loop;

      if Quantity > 0 then
         Adjusted := Adjusted_Sell_Price (State, Price, Quantity);
         if Adjusted < Price then
            Put_Line
              ("Too much land is offered; the price drops to "
               & Img (Adjusted) & " bushels per acre.");
         end if;
         Before := State.Grain;
         Sell_Land (State, Price, Quantity, Adjusted);
         Received := State.Grain - Before;
         Put_Line
           ("Sold " & Img (Quantity) & " acres for "
            & Img (Received) & " bushels.");
      end if;
   end Run_Land_Market;

   procedure Run_Year (State : in out Game_State) is
      Price        : Long_Integer;
      Seed_Amount  : Long_Integer;
      Food_Amount  : Long_Integer;
      Mobilize     : Boolean := False;
      Mercenaries  : Long_Integer;
   begin
      Display_Status (State);
      Generate_Land_Price (State);
      Price := State.Land_Price;
      Put_Line ("Land price: " & Img (Price) & " bushels per acre.");
      Run_Land_Market (State, Price);

      Seed_Amount := Ask_Number
        ("Acres to sow", 0, Max_Seeded_Acres (State));
      Allocate_Seed (State, Seed_Amount);

      Food_Amount := Ask_Number ("Bushels for food", 0, State.Grain);
      Allocate_Food (State, Food_Amount);
      Resolve_Feeding (State);
      if State.Famine_Deaths > 0 then
         Put_Line
           ("Famine! " & Img (State.Famine_Deaths) & " people starved.");
      end if;

      Process_Harvest_And_Rats (State);
      if State.Locust_Occurred then
         Put_Line
           ("Locusts swarmed the fields! Harvest yield is "
            & Img (State.Harvest_Yield) & " bushels per acre.");
      end if;
      if State.Rats_Loss > 0 then
         Put_Line
           ("Rats ate " & Img (State.Rats_Loss) & " bushels of grain.");
      end if;

      Begin_War_Phase (State);
      if State.War_Phase = War_Threat then
         Put_Line ("A neighboring kingdom threatens war!");
         Put_Line
           ("Demand per mercenary: " & Img (State.War_Wage)
            & " bushels.");
         if Mobilization_Available (State) then
            Mobilize := Ask_Yes_No ("Mobilize the peasants?");
         end if;
         Mercenaries := Ask_Number
           ("Mercenaries to hire", 0, Max_Resource);
         Resolve_War_Phase (State, Mobilize, Mercenaries);
         case State.War_Result is
            when War_Peace =>
               Put_Line ("Peace negotiations succeeded.");
            when War_Victory =>
               Put_Line ("The war is won!");
            when War_Defeat =>
               Put_Line ("The war is lost.");
            when War_None =>
               null;
         end case;
         if State.Mercenary_Robbery then
            Put_Line
              ("The mercenaries were not paid and looted the kingdom!");
         end if;
      end if;

      Process_Epidemics_And_Population (State, State.War_Eligible);
      Finish_Year (State);
      Show_Report (State);

      if State.Ending /= In_Progress then
         case State.Ending is
            when Emigrated =>
               Put_Line ("Ending: the people have emigrated.");
            when Deposed =>
               Put_Line ("Ending: the people have deposed the king.");
            when Executed =>
               Put_Line
                 ("Ending: the king has been deposed and executed.");
            when Mercenaries_Seized_Power =>
               Put_Line ("Ending: the mercenaries have seized power.");
            when In_Progress =>
               null;
         end case;
      else
         Put_Line ("Happy New Year!");
         Advance_Year (State);
      end if;
   end Run_Year;

   procedure Play_New_Game is
      State : Game_State;
      Seed  : constant Long_Integer := Choose_Seed;
   begin
      Initialize (State, Seed);
      New_Line;
      Put_Line ("New game. Seed: " & Img (Seed));
      while State.Ending = In_Progress loop
         Run_Year (State);
      end loop;
      New_Line;
   end Play_New_Game;

   procedure Main_Menu is
      Choice : Long_Integer;
   begin
      loop
         New_Line;
         Put_Line ("Main menu:");
         Put_Line ("  1. New game");
         Put_Line ("  2. Help");
         Put_Line ("  3. Exit");
         Choice := Ask_Number ("Choice", 1, 3);
         case Choice is
            when 1 =>
               Play_New_Game;
            when 2 =>
               Show_Help;
            when 3 =>
               Put_Line ("Goodbye.");
               exit;
            when others =>
               null;
         end case;
      end loop;
   end Main_Menu;

begin
   declare
      Valid : Boolean;
   begin
      Parse_Arguments (Valid);
      if not Valid then
         CL.Set_Exit_Status (CL.Failure);
         return;
      end if;
   end;

   Put_Line ("KINGDOM OF EUPHORIA - 1984 BASIC EDITION");
   Put_Line
     ("An independent Ada 2022 implementation of the 1984 D3-28 BASIC game.");
   New_Line;
   Main_Menu;
exception
   when End_Of_Input =>
      New_Line;
      Put_Line ("Goodbye.");
end Euforia_1984.Main;
