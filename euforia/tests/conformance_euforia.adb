with Ada.Command_Line;
with Ada.Exceptions;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with GNAT.Expect;
with GNAT.OS_Lib;

procedure Conformance_Euforia is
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
         Put_Line ("FAIL " & Name & ": " & Ada.Exceptions.Exception_Message (E));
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
      return "euforia/tests/fixtures/" & Name & Extension;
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

   function Count_Occurrences (Text : String; Pattern : String) return Natural is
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

   procedure Run_Euforia (Input : String; Output : out Unbounded_String) is
      Seed_Args : constant GNAT.OS_Lib.Argument_List :=
        [1 => new String'("--seed"), 2 => new String'("12345")];
      Status : aliased Integer := 0;
      Raw    : constant String :=
        GNAT.Expect.Get_Command_Output
          (Command   => "euforia/dest/euforia-main",
           Arguments => Seed_Args,
           Input     => Input,
           Status    => Status'Access,
           Err_To_Out => True);
   begin
      if Status /= 0 then
         raise Test_Failure with
           "euforia-main exited with status " & Img (Long_Integer (Status))
           & "; output: " & Raw;
      end if;
      if Has_Crash_Marker (Raw) then
         raise Test_Failure with "crash marker in output: " & Raw;
      end if;
      Output := To_Unbounded_String (Raw);
   end Run_Euforia;

   function Run_Fixture (Context : String; Name : String) return String is
      Input  : constant String := Read_File (Fixture_Path (Name, ".in"));
      Output : Unbounded_String;
   begin
      Run_Euforia (Input, Output);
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
      Check_Contains (Text, "Kingdom of Euphoria - Help", Ctx);
      Check_Contains
        (Text,
         "Each year you rule for up to 50 years.",
         Ctx);
      Check_Contains (Text, "Goodbye.", Ctx);
      Check_Absent (Text, "Year 1 status:", Ctx);
      Check
        (Count_Occurrences (Text, "Main menu:") = 2,
         Ctx & ": expected main menu twice");
   end Test_Help_Exit;

   procedure Test_Invalid_Input is
      Ctx  : constant String := "invalid_flow";
      Text : constant String := Run_Fixture (Ctx, "invalid_flow");
   begin
      Check
        (Count_Occurrences
           (Text, "Invalid value. Please enter an integer in 1..3.") = 4,
         Ctx & ": unexpected invalid menu count");
      Check
        (Count_Occurrences (Text, "Please answer yes or no.") = 3,
         Ctx & ": unexpected invalid yes/no count");
      Check_Contains (Text, "Declare war on a neighbor? (y/n):", Ctx);
      Check_Contains (Text, "Distribute grain manually? (y/n):", Ctx);
      Check_Contains (Text, "Continue to the next year? (y/n):", Ctx);
      Check_Contains (Text, "Ending: retired after 1 years.", Ctx);
      Check_Contains (Text, "Goodbye.", Ctx);
   end Test_Invalid_Input;

   procedure Test_EOF_Handling is
      Ctx  : constant String := "eof_menu";
      Text : constant String := Run_Fixture (Ctx, "eof_menu");
      Ctx2 : constant String := "eof_game";
      Game : constant String := Run_Fixture (Ctx2, "eof_game");
   begin
      Check_Contains (Text, "End of input. Goodbye.", Ctx);
      Check_Absent (Text, "=== Final report ===", Ctx);
      Check_Contains (Game, "Declare war on a neighbor? (y/n):", Ctx2);
      Check_Contains (Game, "End of input. Goodbye.", Ctx2);
      Check_Absent (Game, "=== Final report ===", Ctx2);
   end Test_EOF_Handling;

   procedure Test_Exchange is
      Ctx  : constant String := "exchange";
      Text : constant String := Run_Fixture (Ctx, "exchange");
   begin
      Check_Contains (Text, "You enter the exchange.", Ctx);
      Check_Contains (Text, "Bought 100 grain for 700 rubles.", Ctx);
      Check_Contains (Text, "Sold 5 land for 1210 rubles.", Ctx);
      Check
        (Count_Occurrences (Text, "Invalid value.") = 4,
         Ctx & ": expected four invalid quantity messages");
      Check_Contains
        (Text,
         "The metropolitan asks for a donation to the temple.",
         Ctx);
      Check_Contains (Text, "Ending: retired after 3 years.", Ctx);
      Check_Contains (Text, "Total score: 111", Ctx);
      Check_Contains (Text, "Rating 2:", Ctx);
   end Test_Exchange;

   procedure Test_Feeding_Boundaries is
      Ctx     : constant String := "manual_warning";
      Warning : constant String := Run_Fixture (Ctx, "manual_warning");
      Ctx2    : constant String := "manual_unrest";
      Unrest  : constant String := Run_Fixture (Ctx2, "manual_unrest");
      Ctx3    : constant String := "manual_revolution";
      Revolt  : constant String := Run_Fixture (Ctx3, "manual_revolution");
   begin
      Check_Contains
        (Warning,
         "The people are underfed: they warn you to feed them.",
         Ctx);
      Check_Contains (Warning, "Ending: retired after 1 years.", Ctx);
      Check_Contains (Warning, "Rating 1:", Ctx);
      Check_Absent (Warning, "The people have revolted!", Ctx);

      Check_Contains
        (Unrest,
         "The people are hungry and restless, but no revolt occurred.",
         Ctx2);
      Check_Contains (Unrest, "Ending: retired after 1 years.", Ctx2);
      Check_Absent (Unrest, "The people have revolted!", Ctx2);

      Check_Contains (Revolt, "The people have revolted!", Ctx3);
      Check_Contains
        (Revolt,
         "Ending: revolution - the people have overthrown the king.",
         Ctx3);
      Check_Contains (Revolt, "Total score: 93", Ctx3);
      Check_Contains (Revolt, "Rating 1:", Ctx3);
      Check_Absent (Revolt, "Continue to the next year?", Ctx3);
      Check_Absent (Revolt, "The people are well fed.", Ctx3);
   end Test_Feeding_Boundaries;

   procedure Test_Caravan is
      Ctx  : constant String := "caravan";
      Text : constant String := Run_Fixture (Ctx, "caravan");
   begin
      Check_Contains
        (Text,
         "Send a caravan for six times the investment?",
         Ctx);
      Check_Contains (Text, "Your caravan returned with", Ctx);
      Check_Contains (Text, "Bandits attacked the caravan and stole", Ctx);
      Check_Contains (Text, "Ending: retired after 10 years.", Ctx);
      Check
        (Count_Occurrences (Text, " status:") = 10,
         Ctx & ": expected ten status reports");
      Check_Contains (Text, "Total score: 195", Ctx);
      Check_Contains (Text, "Rating 2:", Ctx);
   end Test_Caravan;

   procedure Test_Temple_And_Ball is
      Ctx    : constant String := "temple";
      Temple : constant String := Run_Fixture (Ctx, "temple");
      Ctx2   : constant String := "ball";
      Ball   : constant String := Run_Fixture (Ctx2, "ball");
   begin
      Check_Contains
        (Temple,
         "The metropolitan asks for a donation to the temple.",
         Ctx);
      Check_Contains (Temple, "The metropolitan is pleased.", Ctx);
      Check_Contains (Temple, "Ending: retired after 4 years.", Ctx);
      Check_Contains (Temple, "Total score: 119", Ctx);
      Check_Contains (Temple, "Rating 2:", Ctx);

      Check_Contains (Ball, "Hold a New Year ball? (y/n):", Ctx2);
      Check_Contains (Ball, "The courtiers thank you for the ball.", Ctx2);
      Check_Contains (Ball, "Ending: retired after 3 years.", Ctx2);
      Check_Contains (Ball, "Total score: 111", Ctx2);
      Check_Contains (Ball, "Rating 2:", Ctx2);
   end Test_Temple_And_Ball;

   procedure Test_Marriage_And_Death is
      Ctx  : constant String := "marriage_refusal";
      Text : constant String := Run_Fixture (Ctx, "marriage_refusal");
   begin
      Check_Contains
        (Text,
         "A neighboring ruler proposes marriage to his daughter.",
         Ctx);
      Check_Contains (Text, "Accept the marriage? (y/n):", Ctx);
      Check_Contains (Text, "You refused; the neighbor is offended.", Ctx);
      Check_Contains
        (Text,
         "A neighboring ruler attacks to avenge a refused marriage.",
         Ctx);
      Check_Contains (Text, "You won the war!", Ctx);
      Check_Contains (Text, "The king needs a shaman.", Ctx);
      Check_Contains (Text, "The king died.", Ctx);
      Check_Contains (Text, "Ending: the king has died.", Ctx);
      Check_Contains (Text, "Total score: 766", Ctx);
      Check_Contains (Text, "Rating 4: Now something is working.", Ctx);
      Check_Contains (Text, "Year 22 status:", Ctx);
   end Test_Marriage_And_Death;

   procedure Test_Full_Fifty_Years is
      Ctx  : constant String := "full_50_years";
      Text : constant String := Run_Fixture (Ctx, "full_50_years");
   begin
      Check
        (Count_Occurrences (Text, " status:") = 50,
         Ctx & ": expected fifty status reports");
      Check_Contains
        (Text,
         "Ending: the 50-year term is complete.",
         Ctx);
      Check_Contains (Text, "Total score: 9155", Ctx);
      Check_Contains
        (Text,
         "Rating 7: Impressive; a professional performance.",
         Ctx);
      Check_Contains (Text, "You won the war!", Ctx);
      Check_Contains (Text, "You lost the war.", Ctx);
      Check_Contains (Text, "You received an inheritance:", Ctx);
      Check_Contains (Text, "A son was born!", Ctx);
      Check_Contains (Text, "The queen died; the funeral cost", Ctx);
      Check_Contains (Text, "The queen asks for a new dress.", Ctx);
      Check_Contains (Text, "The queen asks for a ball.", Ctx);
      Check_Contains (Text, "You refused the request.", Ctx);
      Check_Contains (Text, "The king survived.", Ctx);
      Check_Contains (Text, "The vizier was caught and", Ctx);
      Check_Contains (Text, "Rats ate", Ctx);
      Check_Contains (Text, "Automatic allocation: food", Ctx);
      Check_Absent (Text, "End of input.", Ctx);
      Check_Absent (Text, "The people have revolted!", Ctx);
      Check_Absent (Text, "The king died.", Ctx);
   end Test_Full_Fifty_Years;

   procedure Test_Determinism_And_Seed is
      Input  : constant String :=
        Read_File (Fixture_Path ("exchange", ".in"));
      Golden : constant String :=
        Without_Trailing_LF (Read_File (Fixture_Path ("exchange", ".out")));
      Out1, Out2 : Unbounded_String;
      Bad_Args : constant GNAT.OS_Lib.Argument_List :=
        [1 => new String'("--seed"), 2 => new String'("0")];
      Status : aliased Integer := 0;
      Bad_Output : constant String :=
        GNAT.Expect.Get_Command_Output
          (Command   => "euforia/dest/euforia-main",
           Arguments => Bad_Args,
           Input     => "",
           Status    => Status'Access,
           Err_To_Out => True);
   begin
      Run_Euforia (Input, Out1);
      Run_Euforia (Input, Out2);
      Check (Out1 = Out2, "determinism: repeated seeded runs differ");
      Check
        (To_String (Out1) = Golden,
         "determinism: seeded run differs from golden fixture");
      Check (Status /= 0, "seed: invalid --seed value accepted");
      Check
        (Ada.Strings.Fixed.Index
           (Bad_Output, "Error: --seed requires an integer in 1..") > 0,
         "seed: missing error message for invalid seed");
   end Test_Determinism_And_Seed;

begin
   Run_Test ("euforia_help_exit", Test_Help_Exit'Access);
   Run_Test ("euforia_invalid_input", Test_Invalid_Input'Access);
   Run_Test ("euforia_eof_handling", Test_EOF_Handling'Access);
   Run_Test ("euforia_exchange", Test_Exchange'Access);
   Run_Test ("euforia_feeding_boundaries", Test_Feeding_Boundaries'Access);
   Run_Test ("euforia_caravan", Test_Caravan'Access);
   Run_Test ("euforia_temple_and_ball", Test_Temple_And_Ball'Access);
   Run_Test ("euforia_marriage_and_death", Test_Marriage_And_Death'Access);
   Run_Test ("euforia_full_fifty_years", Test_Full_Fifty_Years'Access);
   Run_Test ("euforia_determinism_and_seed", Test_Determinism_And_Seed'Access);

   if Failed = 0 then
      Put_Line ("All 10 Euphoria conformance tests passed.");
   else
      Put_Line ("FAILED: " & Img (Long_Integer (Failed)) & " test(s).");
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Conformance_Euforia;
