pragma SPARK_Mode (Off);

with Ada.Text_IO;       use Ada.Text_IO;
with Ada.Strings.Fixed; use Ada.Strings.Fixed;
with Ada.Real_Time;     use Ada.Real_Time;
with Ada.Calendar;
with Ada.Calendar.Formatting;
with Ada.Characters.Handling;

package body Balisa.Events is

   Log_File   : File_Type;
   Is_Open    : Boolean := False;
   Investig   : Boolean := False;
   Seq_Number : U64 := 0;

   --  PII tokens that we redact from the Detail string when not in
   --  investigation mode. Matched case-insensitively, prefix-only.
   type Token_Array is array (Positive range <>) of access constant String;
   PII_Tokens : constant Token_Array :=
     (1 => new String'("driver_id="),
      2 => new String'("trainset="),
      3 => new String'("nid_engine="));

   ---------------------------------------------------------------------------
   --  Redact PII tokens. Replaces the value (up to the next space) with
   --  '*' characters. Operates on a fixed-size buffer.
   ---------------------------------------------------------------------------

   function Redact (S : String) return String is
      Result : String := S;
      Lower  : String := S;
   begin
      for I in Lower'Range loop
         Lower (I) := Ada.Characters.Handling.To_Lower (Lower (I));
      end loop;

      for T of PII_Tokens loop
         declare
            Idx : Natural := Index (Lower, T.all);
         begin
            if Idx > 0 then
               Idx := Idx + T.all'Length;
               while Idx <= Result'Last and then Result (Idx) /= ' ' loop
                  Result (Idx) := '*';
                  Idx := Idx + 1;
               end loop;
            end if;
         end;
      end loop;
      return Result;
   end Redact;

   ---------------------------------------------------------------------------
   --  Open / Close
   ---------------------------------------------------------------------------

   procedure Open (Path : String; Investigation : Boolean := False) is
   begin
      if Is_Open then
         return;
      end if;
      begin
         Open (Log_File, Append_File, Path);
      exception
         when others =>
            Create (Log_File, Out_File, Path);
      end;
      Is_Open  := True;
      Investig := Investigation;
   end Open;

   procedure Close is
   begin
      if Is_Open then
         Close (Log_File);
         Is_Open := False;
      end if;
   end Close;

   ---------------------------------------------------------------------------
   --  Record_Event
   --
   --  One line per event:  <seq> <iso8601> <kind> <detail>
   ---------------------------------------------------------------------------

   procedure Record_Event (Kind : Event_Kind; Detail : String) is
      use Ada.Calendar;
      D   : constant String := (if Investig then Detail else Redact (Detail));
      Now : constant Time   := Clock;
   begin
      if not Is_Open then
         return;
      end if;
      Seq_Number := Seq_Number + 1;
      Put_Line
        (Log_File,
         U64'Image (Seq_Number) & " " &
         Ada.Calendar.Formatting.Image (Now) & " " &
         Event_Kind'Image (Kind) & " " &
         D);
   end Record_Event;

   function Count return U64 is (Seq_Number);

end Balisa.Events;
