with Ada.Command_Line;
with Ada.Exceptions;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with GNAT.Expect;
with GNAT.OS_Lib;

procedure Conformance_Euforia_1984 is
   use Ada.Strings.Unbounded;
   use Ada.Text_IO;

   Test_Failure : exception;
   Failed       : Natural := 0;

   type Test_Procedure is access procedure;

   function Img (Value : Long_Integer) return String is
      Local : constant String := Long_Integer'Image (Value);
   begin
      if Local'Length > 0 and then Local (Local'First) = ' ' then
         return Local (Local'First + 1 .. Local'Last);
      end if;
      return Local;
   end Img;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Test_Failure with Message;
      end if;
   end Check;

   procedure Run_Test (Name : String; Proc : Test_Procedure) is
   begin
      Proc.all;
      Put_Line ("OK   " & Name);
   exception
      when E : Test_Failure =>
         Failed := Failed + 1;
         Put_Line ("FAIL " & Name & ": " & Ada.Exceptions.Exception_Message (E));
      when E : others =>
         Failed := Failed + 1;
         Put_Line
           ("FAIL " & Name & ": " & Ada.Exceptions.Exception_Message (E));
   end Run_Test;

   function Read_File (Path : String) return String is
      File : File_Type;
      Text : Unbounded_String := Null_Unbounded_String;
   begin
      Open (File, In_File, Path);
      while not End_Of_File (File) loop
         Append (Text, Get_Line (File));
         Append (Text, Character'Val (10));
      end loop;
      Close (File);
      return To_String (Text);
   exception
      when others =>
         if Is_Open (File) then
            Close (File);
         end if;
         raise;
   end Read_File;

   function Fixture_Path (Name : String; Extension : String) return String is
   begin
      return "euforia_1984/tests/fixtures/" & Name & Extension;
   end Fixture_Path;

   function Without_Trailing_LF (S : String) return String is
   begin
      if S'Length > 0 and then S (S'Last) = Character'Val (10) then
         return S (S'First .. S'Last - 1);
      end if;
      return S;
   end Without_Trailing_LF;

   function Has_Crash_Marker (S : String) return Boolean is
   begin
      return Ada.Strings.Fixed.Index (S, "raised ") > 0
        or else Ada.Strings.Fixed.Index (S, "CONSTRAINT_ERROR") > 0
        or else Ada.Strings.Fixed.Index (S, "PROGRAM_ERROR") > 0
        or else Ada.Strings.Fixed.Index (S, "STORAGE_ERROR") > 0
        or else Ada.Strings.Fixed.Index (S, "TASKING_ERROR") > 0;
   end Has_Crash_Marker;

   function Count_Occurrences
     (Text    : String;
      Pattern : String) return Natural
   is
      Pos   : Natural := Text'First;
      Count : Natural := 0;
   begin
      if Text'Length = 0 or else Pattern'Length = 0 then
         return 0;
      end if;
      while Pos <= Text'Last loop
         declare
            Found : constant Natural :=
              Ada.Strings.Fixed.Index
                (Source => Text, Pattern => Pattern, From => Pos);
         begin
            exit when Found = 0;
            Count := Count + 1;
            Pos := Found + Pattern'Length;
         end;
      end loop;
      return Count;
   end Count_Occurrences;

   procedure Check_Contains
     (Text    : String;
      Pattern : String;
      Context : String)
   is
   begin
      Check
        (Ada.Strings.Fixed.Index (Text, Pattern) > 0,
         Context & ": missing text: " & Pattern);
   end Check_Contains;

   procedure Check_Absent
     (Text    : String;
      Pattern : String;
      Context : String)
   is
   begin
      Check
        (Ada.Strings.Fixed.Index (Text, Pattern) = 0,
         Context & ": unexpected text: " & Pattern);
   end Check_Absent;

   procedure Run_1984
     (Input  : String;
      Output : out Unbounded_String)
   is
      Seed_Args : constant GNAT.OS_Lib.Argument_List :=
        [1 => new String'("--seed"), 2 => new String'("12345")];
      Status : aliased Integer := 0;
      Raw    : constant String :=
        GNAT.Expect.Get_Command_Output
          (Command   => "euforia_1984/dest/euforia-1984",
           Arguments => Seed_Args,
           Input     => Input,
           Status    => Status'Access,
           Err_To_Out => True);
   begin
      if Status /= 0 then
         raise Test_Failure with
           "euforia-1984 exited with status " & Img (Long_Integer (Status))
           & "; output: " & Raw;
      end if;
      if Has_Crash_Marker (Raw) then
         raise Test_Failure with "crash marker in output: " & Raw;
      end if;
      Output := To_Unbounded_String (Raw);
   end Run_1984;

   procedure Run_Invalid_Seed
     (Value  : String;
      Output : out Unbounded_String;
      Status : out Integer)
   is
      Args : constant GNAT.OS_Lib.Argument_List :=
        [1 => new String'("--seed"), 2 => new String'(Value)];
      Local_Status : aliased Integer := 0;
      Raw : constant String :=
        GNAT.Expect.Get_Command_Output
          (Command   => "euforia_1984/dest/euforia-1984",
           Arguments => Args,
           Input     => "",
           Status    => Local_Status'Access,
           Err_To_Out => True);
   begin
      Output := To_Unbounded_String (Raw);
      Status := Local_Status;
   end Run_Invalid_Seed;

   function Run_Fixture (Context : String; Name : String) return String is
      Input  : constant String := Read_File (Fixture_Path (Name, ".in"));
      Output : Unbounded_String;
   begin
      Run_1984 (Input, Output);
      declare
         Text   : constant String := To_String (Output);
         Golden : constant String := Read_File (Fixture_Path (Name, ".out"));
      begin
         Check
           (Text = Without_Trailing_LF (Golden),
            Context & ": output does not match golden fixture " & Name);
         return Text;
      end;
   end Run_Fixture;

   procedure Test_Help_Exit is
      Ctx  : constant String := "help_exit";
      Text : constant String := Run_Fixture (Ctx, "help_exit");
   begin
      Check_Contains (Text, "Kingdom of Euphoria - 1984 BASIC variant - Help", Ctx);
      Check_Contains (Text, "Sow up to 10 acres per person", Ctx);
      Check_Contains (Text, "Goodbye.", Ctx);
      Check_Absent (Text, "=== Year 1 ===", Ctx);
      Check
        (Count_Occurrences (Text, "Main menu:") = 2,
         Ctx & ": expected main menu twice");
   end Test_Help_Exit;

   procedure Test_EOF_Handling is
      Ctx  : constant String := "eof_menu";
      Text : constant String := Run_Fixture (Ctx, "eof_menu");
      Game : constant String := Run_Fixture ("normal_play", "normal_play");
   begin
      Check_Contains (Text, "Goodbye.", Ctx);
      Check_Absent (Text, "=== Year 1 ===", Ctx);
      Check_Contains (Game, "=== Year 4 ===", "normal_play");
      Check_Contains (Game, "Goodbye.", "normal_play");
      Check_Absent (Game, "Ending:", "normal_play");
   end Test_EOF_Handling;

   procedure Test_Invalid_Input is
      Ctx  : constant String := "invalid_flow";
      Text : constant String := Run_Fixture (Ctx, "invalid_flow");
   begin
      Check
        (Count_Occurrences
           (Text, "Invalid value. Please enter an integer in 1..3.") = 2,
         Ctx & ": unexpected invalid menu count");
      Check
        (Count_Occurrences
           (Text, "Invalid value. Please enter an integer in 0..100000000.") = 2,
         Ctx & ": unexpected invalid integer count");
      Check
        (Count_Occurrences
           (Text,
            "You do not have enough grain or land room for that purchase.")
         = 1,
         Ctx & ": expected unaffordable message");
      Check
        (Count_Occurrences
           (Text, "A king without land is not a king!") = 1,
         Ctx & ": expected last-acre message");
      Check
        (Count_Occurrences
           (Text, "You do not have that much land.") = 1,
         Ctx & ": expected too-much-land message");
      Check
        (Count_Occurrences
           (Text, "Invalid value. Please enter an integer in 0..1000.") = 1,
         Ctx & ": expected sowing range message");
      Check
        (Count_Occurrences
           (Text, "Invalid value. Please enter an integer in 0..5000.") = 1,
         Ctx & ": expected food range message");
      Check
        (Count_Occurrences (Text, "Please answer yes or no (1/0).") = 1,
         Ctx & ": expected yes/no error");
      Check_Contains (Text, "Famine! 89 people starved.", Ctx);
      Check_Contains (Text, "Peace negotiations succeeded.", Ctx);
      Check_Contains
        (Text, "Ending: the people have deposed the king.", Ctx);
      Check_Contains (Text, "Goodbye.", Ctx);
   end Test_Invalid_Input;

   procedure Test_Famine_Emigration is
      Ctx  : constant String := "famine_emigration";
      Text : constant String := Run_Fixture (Ctx, "famine_emigration");
   begin
      Check_Contains (Text, "Famine! 100 people starved.", Ctx);
      Check_Contains (Text, "Final population: 0", Ctx);
      Check_Contains (Text, "Ending: the people have emigrated.", Ctx);
      Check_Contains (Text, "Goodbye.", Ctx);
   end Test_Famine_Emigration;

   procedure Test_Normal_Play is
      Ctx  : constant String := "normal_play";
      Text : constant String := Run_Fixture (Ctx, "normal_play");
   begin
      Check_Contains (Text, "Rats ate 1094 bushels of grain.", Ctx);
      Check_Contains (Text, "Disease deaths: 10", Ctx);
      Check_Contains (Text, "A neighboring kingdom threatens war!", Ctx);
      Check_Contains (Text, "Peace negotiations succeeded.", Ctx);
      Check_Contains (Text, "The war is won!", Ctx);
      Check_Contains (Text, "Land gained in war: 750 acres", Ctx);
      Check_Contains (Text, "Grain gained in war: 1890 bushels", Ctx);
      Check_Contains (Text, "Mercenaries paid: 1880 bushels", Ctx);
      Check_Contains (Text, "=== Year 3 report ===", Ctx);
      Check_Absent (Text, "Ending:", Ctx);
   end Test_Normal_Play;

   procedure Test_Land_Market is
      Ctx  : constant String := "land_market";
      Text : constant String := Run_Fixture (Ctx, "land_market");
   begin
      Check_Contains
        (Text,
         "Too much land is offered; the price drops to 28 bushels per acre.",
         Ctx);
      Check_Contains (Text, "Sold 200 acres for 5600 bushels.", Ctx);
      Check_Contains (Text, "Bought 100 acres for 2400 bushels.", Ctx);
      Check_Contains (Text, "Land sold: 200 acres", Ctx);
      Check_Contains (Text, "Land bought: 100 acres", Ctx);
      Check_Contains (Text, "Grain received for land: 5600 bushels", Ctx);
      Check_Contains (Text, "Grain paid for land: 2400 bushels", Ctx);
      Check_Contains (Text, "Peace negotiations succeeded.", Ctx);
      Check_Contains (Text, "Mercenaries paid: 930 bushels", Ctx);
      Check_Contains (Text, "Goodbye.", Ctx);
   end Test_Land_Market;

   procedure Test_Long_Locust is
      Ctx  : constant String := "long_locust";
      Text : constant String := Run_Fixture (Ctx, "long_locust");
   begin
      Check_Contains
        (Text, "Locusts swarmed the fields! Harvest yield is 1 bushels per acre.",
         Ctx);
      Check_Contains (Text, "The war is lost.", Ctx);
      Check_Contains
        (Text, "Ending: the king has been deposed and executed.", Ctx);
      Check_Contains (Text, "Mercenaries paid: 1920 bushels", Ctx);
      Check_Contains (Text, "Goodbye.", Ctx);
   end Test_Long_Locust;

   procedure Test_Determinism is
      Input  : constant String :=
        Read_File (Fixture_Path ("normal_play", ".in"));
      First  : Unbounded_String;
      Second : Unbounded_String;
   begin
      Run_1984 (Input, First);
      Run_1984 (Input, Second);
      Check (To_String (First) = To_String (Second),
             "same seed and input must produce identical output");
   end Test_Determinism;

   procedure Test_Invalid_Seed is
      Output : Unbounded_String;
      Status : Integer;
   begin
      Run_Invalid_Seed ("0", Output, Status);
      Check (Status /= 0, "seed 0 must fail");
      Check_Contains
        (To_String (Output), "Error: --seed requires an integer", "seed 0");
      Run_Invalid_Seed ("abc", Output, Status);
      Check (Status /= 0, "non-numeric seed must fail");
      Check_Contains
        (To_String (Output), "Error: --seed requires an integer", "seed abc");
   end Test_Invalid_Seed;

   procedure Run (Name : String; Proc : Test_Procedure) is
   begin
      Run_Test (Name, Proc);
   end Run;

begin
   Run ("help_exit", Test_Help_Exit'Access);
   Run ("eof_handling", Test_EOF_Handling'Access);
   Run ("invalid_input", Test_Invalid_Input'Access);
   Run ("famine_emigration", Test_Famine_Emigration'Access);
   Run ("normal_play", Test_Normal_Play'Access);
   Run ("land_market", Test_Land_Market'Access);
   Run ("long_locust", Test_Long_Locust'Access);
   Run ("determinism", Test_Determinism'Access);
   Run ("invalid_seed", Test_Invalid_Seed'Access);

   if Failed = 0 then
      Put_Line ("All 9 euforia_1984 conformance tests passed.");
   else
      Put_Line ("Failures:" & Natural'Image (Failed));
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Conformance_Euforia_1984;
