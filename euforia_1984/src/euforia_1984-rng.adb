package body Euforia_1984.RNG with SPARK_Mode => On is
   procedure Reset (Gen : out Generator; Seed : Long_Integer) is
   begin
      Gen.Seed := Seed;
   end Reset;

   procedure Draw
     (Gen   : in out Generator;
      Limit : Long_Integer;
      Value : out Long_Integer)
   is
      Bucket : Long_Integer;
      Cutoff : Long_Integer;
   begin
      if Limit = 0 then
         Value := 0;
         return;
      end if;

      Bucket := Modulus / Limit;
      Cutoff := Bucket * Limit;

      loop
         Gen.Seed := (Multiplier * Gen.Seed) mod Modulus;
         exit when Gen.Seed <= Cutoff;
      end loop;

      Value := (Gen.Seed - 1) / Bucket;
   end Draw;

   procedure Unit_Roll
     (Gen  : in out Generator;
      Roll : out Long_Integer)
   is
   begin
      Draw (Gen, Unit_Modulus, Roll);
   end Unit_Roll;
end Euforia_1984.RNG;
