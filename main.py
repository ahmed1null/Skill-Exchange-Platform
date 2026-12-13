import tkinter as tk
from tkinter import ttk, messagebox, simpledialog
import psycopg2
from psycopg2 import Error
import re

DB_CONFIG = {
    "host": "localhost",
    "database": "skill_exchange_db",
    "user": "postgres",
    "password": "123456",
    "port": 5432
}


class SkillExchangeApp:
    def __init__(self, root):
        self.root = root
        self.root.title("Skill Exchange Platform | Admin Dashboard")
        self.root.geometry("1350x780")
        self.root.minsize(1100, 650)
        self.root.configure(bg="#eef2f7")

        self.colors = {
            "navy": "#172554",
            "blue": "#2563eb",
            "green": "#15803d",
            "red": "#b91c1c",
            "orange": "#c2410c",
            "purple": "#6d28d9",
            "white": "#ffffff",
            "bg": "#eef2f7",
            "text": "#172033"
        }

        self.tables = {}
        self.search_vars = {}
        self.build_style()
        self.build_header()
        self.build_tabs()
        self.root.protocol("WM_DELETE_WINDOW", self.close_app)
        self.check_database_connection()

    def check_database_connection(self):
        try:
            with self.connect() as conn:
                with conn.cursor() as cur:
                    cur.execute("SELECT current_database(), current_user")
                    database_name, database_user = cur.fetchone()

            self.status.config(
                text=f"Connected: {database_name} | {database_user}",
                fg="#bbf7d0"
            )
            self.refresh_all()
        except Exception as exc:
            self.status.config(text="Database connection failed", fg="#fecaca")
            messagebox.showerror(
                "Cannot connect to PostgreSQL",
                "The GUI opened, but it could not connect to the database.\n\n"
                "Check that PostgreSQL is running, the database exists, and DB_CONFIG "
                "contains the correct username and password.\n\n"
                f"Details: {exc}"
            )

    def build_style(self):
        style = ttk.Style()
        style.theme_use("clam")
        style.configure("TNotebook", background=self.colors["bg"], borderwidth=0)
        style.configure(
            "TNotebook.Tab", padding=(15, 9), font=("Segoe UI", 10, "bold"),
            background="#dbe4f0", foreground=self.colors["text"]
        )
        style.map("TNotebook.Tab", background=[("selected", self.colors["white"])])
        style.configure(
            "Treeview", background="white", fieldbackground="white",
            foreground=self.colors["text"], rowheight=29, font=("Segoe UI", 9)
        )
        style.configure(
            "Treeview.Heading", background="#dbeafe", foreground="#172554",
            font=("Segoe UI", 9, "bold"), padding=8
        )
        style.map("Treeview", background=[("selected", "#bfdbfe")],
                  foreground=[("selected", "#172554")])

    def connect(self):
        return psycopg2.connect(
            connect_timeout=5,
            application_name="Skill Exchange Admin Dashboard",
            **DB_CONFIG
        )

    def query(self, sql, params=None, fetch=True):
        conn = None
        try:
            conn = self.connect()
            with conn.cursor() as cur:
                cur.execute(sql, params or ())
                result = cur.fetchall() if fetch and cur.description else None
            conn.commit()
            return result
        except Exception:
            if conn:
                conn.rollback()
            raise
        finally:
            if conn:
                conn.close()

    def action(self, sql, params=None):
        return self.query(sql, params, fetch=False)

    def scalar(self, sql, params=None):
        rows = self.query(sql, params, fetch=True)
        return rows[0][0] if rows and rows[0] else None

    def safe_action(self, sql, params=None, success="Operation completed successfully."):
        try:
            self.action(sql, params)
            self.refresh_all()
            messagebox.showinfo("Success", success)
        except psycopg2.IntegrityError as exc:
            messagebox.showerror(
                "Database Constraint",
                "The operation conflicts with database rules or related records.\n\n"
                + str(exc).splitlines()[0]
            )
        except psycopg2.Error as exc:
            messagebox.showerror("Database Error", str(exc).strip())
        except Exception as exc:
            messagebox.showerror("Error", str(exc))

    def ask(self, title, prompt, initial=None, required=True, secret=False):
        value = simpledialog.askstring(
            title, prompt, initialvalue=initial, parent=self.root,
            show="*" if secret else None
        )
        if value is None:
            return None
        value = value.strip()
        if required and not value:
            messagebox.showwarning("Missing information", "This field is required.")
            return None
        return value

    def ask_int(self, title, prompt):
        value = simpledialog.askinteger(title, prompt, parent=self.root, minvalue=1)
        return value

    def ask_float(self, title, prompt):
        value = simpledialog.askfloat(title, prompt, parent=self.root, minvalue=0.01)
        return value

    def build_header(self):
        header = tk.Frame(self.root, bg=self.colors["navy"], height=90)
        header.pack(fill="x")
        header.pack_propagate(False)

        tk.Label(
            header, text="SKILL EXCHANGE PLATFORM",
            font=("Segoe UI", 22, "bold"), bg=self.colors["navy"], fg="white"
        ).pack(anchor="w", padx=25, pady=(15, 0))

        tk.Label(
            header, text="Management Dashboard  •  PostgreSQL",
            font=("Segoe UI", 10), bg=self.colors["navy"], fg="#bfdbfe"
        ).pack(anchor="w", padx=27)

        self.status = tk.Label(
            header, text="Connected dashboard", bg=self.colors["navy"],
            fg="#bbf7d0", font=("Segoe UI", 9, "bold")
        )
        self.status.pack(anchor="e", padx=25, pady=(0, 12))

    def build_tabs(self):
        self.notebook = ttk.Notebook(self.root)
        self.notebook.pack(fill="both", expand=True, padx=16, pady=16)

        self.add_tab("Users", "users",
            ["ID", "Name", "Email", "Location", "Status"],
            """SELECT user_id, full_name, email, COALESCE(location,''), account_status
               FROM users ORDER BY user_id""",
            self.add_user, self.edit_user, self.delete_user)

        self.add_tab("Skills", "skills",
            ["ID", "Skill", "Category", "Description"],
            """SELECT skill_id, skill_name, category, COALESCE(description,'')
               FROM skills ORDER BY skill_id""",
            self.add_skill, self.edit_skill, self.delete_skill)

        self.add_tab("Offered Skills", "offers",
            ["User ID", "User", "Skill ID", "Skill", "Level", "Description"],
            """SELECT us.user_id, u.full_name, us.skill_id, s.skill_name,
                      us.proficiency_level, COALESCE(us.description,'')
               FROM user_skills us JOIN users u ON u.user_id=us.user_id
               JOIN skills s ON s.skill_id=us.skill_id
               ORDER BY u.full_name, s.skill_name""",
            self.add_offer, self.edit_offer, self.delete_offer)

        self.add_tab("Wanted Skills", "wanted",
            ["User ID", "User", "Skill ID", "Skill", "Desired Level"],
            """SELECT ws.user_id, u.full_name, ws.skill_id, s.skill_name, ws.desired_level
               FROM wanted_skills ws JOIN users u ON u.user_id=ws.user_id
               JOIN skills s ON s.skill_id=ws.skill_id
               ORDER BY u.full_name, s.skill_name""",
            self.add_wanted, self.edit_wanted, self.delete_wanted)

        self.add_tab("Exchange Requests", "requests",
            ["ID", "Requester", "Recipient", "Type", "Requested Skill", "Offered Skill", "Credits", "Status"],
            """SELECT request_id, requester_name, recipient_name, exchange_type,
                      requested_skill, COALESCE(offered_skill,''), COALESCE(credit_amount,0), request_status
               FROM vw_exchange_details ORDER BY request_id""",
            self.add_request, self.respond_request, self.cancel_request,
            third_label="Cancel Request", second_label="Accept / Reject")

        self.add_tab("Sessions", "sessions",
            ["ID", "Request", "Teacher", "Learner", "Start", "End", "Status"],
            """SELECT session_id, request_id, teacher_name, learner_name,
                      start_time, end_time, session_status
               FROM vw_user_session_history ORDER BY start_time""",
            self.add_session, self.reschedule_session, self.cancel_session,
            second_label="Reschedule", third_label="Cancel Session")

        self.add_tab("Messages", "messages",
            ["ID", "Request", "Sender", "Message", "Sent At", "Read At"],
            """SELECT m.message_id, c.request_id, u.full_name, m.message_text,
                      m.sent_at, COALESCE(m.read_at::text,'')
               FROM messages m JOIN conversations c ON c.conversation_id=m.conversation_id
               JOIN users u ON u.user_id=m.sender_id ORDER BY m.sent_at""",
            self.send_message, None, None)

        self.add_tab("Reviews", "reviews",
            ["ID", "Request", "Reviewer", "Reviewed User", "Rating", "Comment"],
            """SELECT r.review_id, r.request_id, reviewer.full_name,
                      reviewed.full_name, r.rating, COALESCE(r.comment,'')
               FROM reviews r JOIN users reviewer ON reviewer.user_id=r.reviewer_id
               JOIN users reviewed ON reviewed.user_id=r.reviewed_user_id
               ORDER BY r.review_id""",
            self.add_review, None, None)

        self.add_tab("Credit Accounts", "credits",
            ["Account ID", "User ID", "User", "Balance"],
            """SELECT ca.account_id, ca.user_id, u.full_name, ca.balance
               FROM credit_accounts ca JOIN users u ON u.user_id=ca.user_id
               ORDER BY ca.account_id""",
            self.add_credit, None, None)

        self.add_tab("Skill Matches", "matches",
            ["Learner", "Skill", "Teacher", "Teacher Level"],
            """SELECT learner_name, skill_name, teacher_name, proficiency_level
               FROM vw_user_skill_matches ORDER BY skill_name, learner_name""",
            None, None, None)

        self.add_tab("Credit History", "credit_history",
            ["Transaction", "User ID", "Request", "Type", "Amount", "Date", "Description"],
            """SELECT transaction_id, user_id, COALESCE(request_id,0),
                      transaction_type, amount, transaction_date, COALESCE(description,'')
               FROM vw_credit_transaction_history ORDER BY transaction_date DESC""",
            None, None, None)

    def add_tab(self, title, key, columns, sql, add_fn=None, edit_fn=None,
                delete_fn=None, second_label="Edit Selected", third_label="Delete Selected"):
        frame = ttk.Frame(self.notebook)
        self.notebook.add(frame, text=title)

        toolbar = tk.Frame(frame, bg="white")
        toolbar.pack(fill="x", padx=10, pady=(10, 5))

        search_var = tk.StringVar()
        self.search_vars[key] = search_var
        tk.Entry(toolbar, textvariable=search_var, width=28, font=("Segoe UI", 10)).pack(
            side="left", padx=(8, 5), pady=9
        )
        tk.Button(toolbar, text="Refresh", command=lambda k=key: self.load_table(k),
                  bg=self.colors["blue"], fg="white", relief="flat", padx=14).pack(side="left", padx=4)
        tk.Button(toolbar, text="Search in table", command=lambda k=key: self.filter_table(k),
                  bg="#475569", fg="white", relief="flat", padx=14).pack(side="left", padx=4)

        if add_fn:
            tk.Button(toolbar, text="Add", command=add_fn, bg=self.colors["green"],
                      fg="white", relief="flat", padx=14).pack(side="left", padx=4)
        if edit_fn:
            tk.Button(toolbar, text=second_label, command=edit_fn, bg=self.colors["orange"],
                      fg="white", relief="flat", padx=14).pack(side="left", padx=4)
        if delete_fn:
            tk.Button(toolbar, text=third_label, command=delete_fn, bg=self.colors["red"],
                      fg="white", relief="flat", padx=14).pack(side="left", padx=4)

        table_frame = tk.Frame(frame, bg="white")
        table_frame.pack(fill="both", expand=True, padx=10, pady=(5, 10))

        tree = ttk.Treeview(table_frame, columns=columns, show="headings")
        y_scroll = ttk.Scrollbar(table_frame, orient="vertical", command=tree.yview)
        x_scroll = ttk.Scrollbar(table_frame, orient="horizontal", command=tree.xview)
        tree.configure(yscrollcommand=y_scroll.set, xscrollcommand=x_scroll.set)

        for col in columns:
            tree.heading(col, text=col)
            tree.column(col, width=150, minwidth=90, anchor="center")

        tree.grid(row=0, column=0, sticky="nsew")
        y_scroll.grid(row=0, column=1, sticky="ns")
        x_scroll.grid(row=1, column=0, sticky="ew")
        table_frame.rowconfigure(0, weight=1)
        table_frame.columnconfigure(0, weight=1)

        self.tables[key] = {"tree": tree, "sql": sql, "rows": []}

    def load_table(self, key):
        try:
            rows = self.query(self.tables[key]["sql"])
            self.tables[key]["rows"] = rows or []
            tree = self.tables[key]["tree"]
            tree.delete(*tree.get_children())
            for row in rows or []:
                tree.insert("", "end", values=[("" if value is None else str(value)) for value in row])
            self.status.config(text=f"{key.replace('_', ' ').title()} loaded")
        except Exception as exc:
            messagebox.showerror("Load Error", f"Could not load {key}.\n\n{exc}")

    def refresh_all(self):
        for key in self.tables:
            self.load_table(key)

    def filter_table(self, key):
        term = self.search_vars[key].get().strip().lower()
        tree = self.tables[key]["tree"]
        tree.delete(*tree.get_children())
        for row in self.tables[key]["rows"]:
            values = ["" if v is None else str(v) for v in row]
            if not term or any(term in value.lower() for value in values):
                tree.insert("", "end", values=values)

    def selected_values(self, key):
        tree = self.tables[key]["tree"]
        selected = tree.selection()
        if not selected:
            messagebox.showwarning("Select a row", "Please select a row first.")
            return None
        return tree.item(selected[0], "values")

    def confirm(self, message):
        return messagebox.askyesno("Confirm", message)

    def add_user(self):
        name = self.ask("New User", "Full name:")
        if name is None: return
        email = self.ask("New User", "Email:")
        if email is None: return
        if not re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", email):
            messagebox.showwarning("Invalid email", "Enter a valid email address.")
            return

        password = self.ask("New User", "Password:", secret=True)
        if password is None: return
        if len(password) < 8:
            messagebox.showwarning(
                "Weak password",
                "Use a password containing at least 8 characters."
            )
            return
        bio = self.ask("New User", "Bio (optional):", required=False)
        location = self.ask("New User", "Location (optional):", required=False)
        self.safe_action(
            "SELECT register_user(%s,%s,%s,%s,%s)",
            (name, email, password, bio or None, location or None),
            "User registered and credit account created."
        )

    def edit_user(self):
        row = self.selected_values("users")
        if not row: return
        name = self.ask("Edit User", "Full name:", row[1])
        if name is None: return
        bio = self.ask("Edit User", "Bio (leave blank to clear):", required=False)
        location = self.ask("Edit User", "Location (leave blank to clear):", row[3], required=False)
        status = self.ask("Edit User", "Status: active / inactive / suspended", row[4])
        if status is None: return
        if status not in ("active", "inactive", "suspended"):
            messagebox.showwarning("Invalid status", "Status must be active, inactive, or suspended.")
            return
        self.safe_action(
            "UPDATE users SET full_name=%s, bio=%s, location=%s, account_status=%s WHERE user_id=%s",
            (name, bio or None, location or None, status, row[0]),
            "User profile updated."
        )

    def delete_user(self):
        row = self.selected_values("users")
        if not row or not self.confirm(f"Delete user {row[1]}? Related records may prevent deletion."):
            return
        self.safe_action("DELETE FROM users WHERE user_id=%s", (row[0],), "User deleted.")

    def add_skill(self):
        name = self.ask("New Skill", "Skill name:")
        if name is None: return
        category = self.ask("New Skill", "Category:")
        if category is None: return
        description = self.ask("New Skill", "Description (optional):", required=False)
        self.safe_action("SELECT add_skill(%s,%s,%s)", (name, category, description or None), "Skill added.")

    def edit_skill(self):
        row = self.selected_values("skills")
        if not row: return
        name = self.ask("Edit Skill", "Skill name:", row[1])
        if name is None: return
        category = self.ask("Edit Skill", "Category:", row[2])
        if category is None: return
        description = self.ask("Edit Skill", "Description:", row[3], required=False)
        self.safe_action(
            "CALL update_skill(%s,%s,%s,%s)",
            (row[0], name, category, description or None), "Skill updated."
        )

    def delete_skill(self):
        row = self.selected_values("skills")
        if not row or not self.confirm(f"Delete skill {row[1]}? It may be linked to users or requests."):
            return
        self.safe_action("DELETE FROM skills WHERE skill_id=%s", (row[0],), "Skill deleted.")

    def add_offer(self):
        user_id = self.ask_int("Offer Skill", "User ID:")
        if user_id is None: return
        skill_id = self.ask_int("Offer Skill", "Skill ID:")
        if skill_id is None: return
        level = self.ask("Offer Skill", "Level: beginner / intermediate / advanced / expert")
        if level is None: return
        if level.lower() not in ("beginner", "intermediate", "advanced", "expert"):
            messagebox.showwarning("Invalid level", "Choose beginner, intermediate, advanced, or expert.")
            return
        level = level.lower()
        desc = self.ask("Offer Skill", "Description (optional):", required=False)
        self.safe_action("CALL add_user_skill(%s,%s,%s,%s)", (user_id, skill_id, level, desc or None),
                         "Offered skill added.")

    def edit_offer(self):
        row = self.selected_values("offers")
        if not row: return
        level = self.ask("Edit Offer", "Level: beginner / intermediate / advanced / expert", row[4])
        if level is None: return
        if level.lower() not in ("beginner", "intermediate", "advanced", "expert"):
            messagebox.showwarning("Invalid level", "Choose beginner, intermediate, advanced, or expert.")
            return
        level = level.lower()
        desc = self.ask("Edit Offer", "Description:", row[5], required=False)
        self.safe_action("CALL update_user_skill(%s,%s,%s,%s)",
                         (row[0], row[2], level, desc or None), "Offered skill updated.")

    def delete_offer(self):
        row = self.selected_values("offers")
        if not row or not self.confirm("Remove this offered skill?"): return
        self.safe_action("DELETE FROM user_skills WHERE user_id=%s AND skill_id=%s",
                         (row[0], row[2]), "Offered skill removed.")

    def add_wanted(self):
        user_id = self.ask_int("Wanted Skill", "User ID:")
        if user_id is None: return
        skill_id = self.ask_int("Wanted Skill", "Skill ID:")
        if skill_id is None: return
        level = self.ask("Wanted Skill", "Desired level: beginner / intermediate / advanced")
        if level is None: return
        self.safe_action("CALL set_wanted_skill(%s,%s,%s)", (user_id, skill_id, level),
                         "Wanted skill saved.")

    def edit_wanted(self):
        row = self.selected_values("wanted")
        if not row: return
        level = self.ask("Edit Wanted Skill", "Desired level:", row[4])
        if level is None: return
        self.safe_action("CALL set_wanted_skill(%s,%s,%s)", (row[0], row[2], level),
                         "Wanted skill updated.")

    def delete_wanted(self):
        row = self.selected_values("wanted")
        if not row or not self.confirm("Remove this wanted skill?"): return
        self.safe_action("DELETE FROM wanted_skills WHERE user_id=%s AND skill_id=%s",
                         (row[0], row[2]), "Wanted skill removed.")

    def add_request(self):
        requester = self.ask_int("New Request", "Requester user ID:")
        if requester is None: return
        recipient = self.ask_int("New Request", "Recipient user ID:")
        if recipient is None: return
        kind = self.ask("New Request", "Type: DIRECT or CREDIT")
        if kind is None: return
        kind = kind.upper()
        if kind not in ("DIRECT", "CREDIT"):
            messagebox.showwarning("Invalid type", "Type must be DIRECT or CREDIT.")
            return
        requested = self.ask_int("New Request", "Requested skill ID:")
        if requested is None: return
        offered, amount = None, None
        if kind == "DIRECT":
            offered = self.ask_int("New Request", "Offered skill ID:")
            if offered is None: return
        else:
            amount = self.ask_float("New Request", "Credit amount:")
            if amount is None: return
        self.safe_action(
            "SELECT create_exchange_request(%s,%s,%s,%s,%s,%s)",
            (requester, recipient, kind, requested, offered, amount),
            "Exchange request created."
        )

    def respond_request(self):
        row = self.selected_values("requests")
        if not row: return
        decision = self.ask("Respond to Request", "Type accept or reject:")
        if decision is None: return
        decision = decision.lower()
        if decision not in ("accept", "reject"):
            messagebox.showwarning("Invalid choice", "Enter accept or reject.")
            return
        recipient_id = self.ask_int("Respond to Request", "Recipient user ID (check Users tab):")
        if recipient_id is None: return
        self.safe_action("CALL respond_to_exchange_request(%s,%s,%s)",
                         (row[0], recipient_id, decision), f"Request {decision}ed.")

    def cancel_request(self):
        row = self.selected_values("requests")
        if not row: return
        requester_id = self.ask_int("Cancel Request", "Requester user ID:")
        if requester_id is None: return
        if not self.confirm("Cancel this pending request?"): return
        self.safe_action("CALL cancel_exchange_request(%s,%s)", (row[0], requester_id),
                         "Request cancelled.")

    def add_session(self):
        request_id = self.ask_int("Schedule Session", "Accepted request ID:")
        if request_id is None: return
        teacher = self.ask_int("Schedule Session", "Teacher user ID:")
        if teacher is None: return
        learner = self.ask_int("Schedule Session", "Learner user ID:")
        if learner is None: return
        start = self.ask("Schedule Session", "Start time (YYYY-MM-DD HH:MM:SS):")
        if start is None: return
        end = self.ask("Schedule Session", "End time (YYYY-MM-DD HH:MM:SS):")
        if end is None: return
        details = self.ask("Schedule Session", "Meeting details (optional):", required=False)
        self.safe_action(
            "SELECT schedule_session(%s,%s,%s,%s::timestamp,%s::timestamp,%s)",
            (request_id, teacher, learner, start, end, details or None),
            "Session scheduled."
        )

    def reschedule_session(self):
        row = self.selected_values("sessions")
        if not row: return
        user_id = self.ask_int("Reschedule Session", "Your user ID (teacher or learner):")
        if user_id is None: return
        start = self.ask("Reschedule Session", "New start (YYYY-MM-DD HH:MM:SS):")
        if start is None: return
        end = self.ask("Reschedule Session", "New end (YYYY-MM-DD HH:MM:SS):")
        if end is None: return
        self.safe_action("CALL reschedule_session(%s,%s,%s::timestamp,%s::timestamp)",
                         (row[0], user_id, start, end), "Session rescheduled.")

    def cancel_session(self):
        row = self.selected_values("sessions")
        if not row: return
        user_id = self.ask_int("Cancel Session", "Your user ID (teacher or learner):")
        if user_id is None: return
        if not self.confirm("Cancel this session?"): return
        self.safe_action("CALL cancel_session(%s,%s)", (row[0], user_id), "Session cancelled.")

    def send_message(self):
        request_id = self.ask_int("Send Message", "Exchange request ID:")
        if request_id is None: return
        sender_id = self.ask_int("Send Message", "Sender user ID:")
        if sender_id is None: return
        text = self.ask("Send Message", "Message:")
        if text is None: return
        self.safe_action("SELECT send_exchange_message(%s,%s,%s)",
                         (request_id, sender_id, text), "Message sent.")

    def add_review(self):
        request_id = self.ask_int("Submit Review", "Completed request ID:")
        if request_id is None: return
        reviewer = self.ask_int("Submit Review", "Reviewer user ID:")
        if reviewer is None: return
        reviewed = self.ask_int("Submit Review", "Reviewed user ID:")
        if reviewed is None: return
        rating = self.ask_int("Submit Review", "Rating from 1 to 5:")
        if rating is None: return
        if rating < 1 or rating > 5:
            messagebox.showwarning("Invalid rating", "Rating must be between 1 and 5.")
            return
        comment = self.ask("Submit Review", "Comment (optional):", required=False)
        self.safe_action("SELECT submit_review(%s,%s,%s,%s,%s)",
                         (request_id, reviewer, reviewed, rating, comment or None),
                         "Review submitted.")

    def add_credit(self):
        user_id = self.ask_int("Credit Transaction", "User ID:")
        if user_id is None: return
        kind = self.ask("Credit Transaction", "Transaction type: EARN or SPEND")
        if kind is None: return
        kind = kind.upper()
        if kind not in ("EARN", "SPEND"):
            messagebox.showwarning("Invalid type", "Type must be EARN or SPEND.")
            return
        amount = self.ask_float("Credit Transaction", "Amount:")
        if amount is None: return
        request_text = self.ask(
            "Credit Transaction",
            "Request ID (leave blank if none):",
            required=False
        )
        if request_text:
            try:
                request_id = int(request_text)
                if request_id <= 0:
                    raise ValueError
            except ValueError:
                messagebox.showwarning(
                    "Invalid Request ID",
                    "Request ID must be a positive whole number."
                )
                return
        else:
            request_id = None

        description = self.ask(
            "Credit Transaction",
            "Description (optional):",
            required=False
        )
        self.safe_action(
            "SELECT record_credit_transaction(%s,%s,%s,%s,%s)",
            (user_id, kind, amount, request_id, description or None),
            "Credit transaction recorded and balance updated."
        )

    def close_app(self):
        if messagebox.askyesno("Exit", "Are you sure you want to close the dashboard?"):
            self.root.destroy()


class LoginScreen:
    def __init__(self, root):
        self.root = root
        self.root.title("Skill Exchange Platform | Login")
        self.root.geometry("480x430")
        self.root.resizable(False, False)
        self.root.configure(bg="#eef2f7")
        self.build()

    def connect(self):
        return psycopg2.connect(connect_timeout=5, **DB_CONFIG)

    def build(self):
        card = tk.Frame(self.root, bg="white", padx=38, pady=30)
        card.pack(expand=True, padx=35, pady=30, fill="both")
        tk.Label(card, text="SKILL EXCHANGE", bg="white", fg="#172554",
                 font=("Segoe UI", 21, "bold")).pack(pady=(5, 4))
        tk.Label(card, text="Sign in to your account", bg="white", fg="#64748b",
                 font=("Segoe UI", 10)).pack(pady=(0, 25))
        tk.Label(card, text="Email", bg="white", fg="#172033",
                 font=("Segoe UI", 10, "bold")).pack(anchor="w")
        self.email = ttk.Entry(card, font=("Segoe UI", 11))
        self.email.pack(fill="x", ipady=7, pady=(6, 16))
        tk.Label(card, text="Password", bg="white", fg="#172033",
                 font=("Segoe UI", 10, "bold")).pack(anchor="w")
        self.password = ttk.Entry(card, show="*", font=("Segoe UI", 11))
        self.password.pack(fill="x", ipady=7, pady=(6, 22))
        tk.Button(card, text="LOGIN", command=self.login, bg="#2563eb", fg="white",
                  activebackground="#1d4ed8", activeforeground="white",
                  relief="flat", cursor="hand2", font=("Segoe UI", 11, "bold"),
                  pady=10).pack(fill="x")
        self.root.bind("<Return>", lambda event: self.login())

    def login(self):
        email = self.email.get().strip().lower()
        password = self.password.get()
        if not email or not password:
            messagebox.showwarning("Missing information", "Enter your email and password.")
            return
        try:
            with self.connect() as conn:
                with conn.cursor() as cur:
                    cur.execute("SELECT user_id, full_name FROM authenticate_user(%s, %s)",
                                (email, password))
                    account = cur.fetchone()
                    if not account:
                        messagebox.showerror("Login failed", "Incorrect email or password, or account is inactive.")
                        return
                    user_id, full_name = account
                    cur.execute("SELECT user_role FROM users WHERE user_id=%s", (user_id,))
                    role_row = cur.fetchone()
                    if not role_row:
                        messagebox.showerror("Login failed", "Could not determine account role.")
                        return
                    role = role_row[0]
            self.root.unbind("<Return>")
            for widget in self.root.winfo_children():
                widget.destroy()
            if role == "admin":
                SkillExchangeApp(self.root)
            elif role == "user":
                UserDashboard(self.root, user_id, full_name)
            else:
                messagebox.showerror("Account role", "This account has an invalid role.")
        except Exception as exc:
            messagebox.showerror("Database Error", f"Could not log in.\n\n{exc}")


class UserDashboard:
    def __init__(self, root, user_id, full_name):
        self.root = root
        self.user_id = user_id
        self.full_name = full_name
        self.root.title("Skill Exchange Platform | User Dashboard")
        self.root.geometry("1100x700")
        self.root.minsize(850, 550)
        self.root.configure(bg="#eef2f7")
        self.build()
        self.load_skills()

    def connect(self):
        return psycopg2.connect(connect_timeout=5, **DB_CONFIG)

    def build(self):
        header = tk.Frame(self.root, bg="#172554", padx=24, pady=18)
        header.pack(fill="x")
        tk.Label(header, text=f"Welcome, {self.full_name}", bg="#172554", fg="white",
                 font=("Segoe UI", 19, "bold")).pack(anchor="w")
        tk.Label(header, text="USER DASHBOARD", bg="#172554", fg="#bfdbfe",
                 font=("Segoe UI", 9, "bold")).pack(anchor="w", pady=(3, 0))
        body = tk.Frame(self.root, bg="#eef2f7", padx=20, pady=18)
        body.pack(fill="both", expand=True)
        toolbar = tk.Frame(body, bg="#eef2f7")
        toolbar.pack(fill="x", pady=(0, 12))
        tk.Button(toolbar, text="Refresh", command=self.load_skills, bg="#2563eb", fg="white",
                  relief="flat", padx=16, pady=8).pack(side="left")
        tk.Button(toolbar, text="Add Offered Skill", command=self.add_offer, bg="#15803d", fg="white",
                  relief="flat", padx=16, pady=8).pack(side="left", padx=8)
        tk.Button(toolbar, text="Add Wanted Skill", command=self.add_wanted, bg="#6d28d9", fg="white",
                  relief="flat", padx=16, pady=8).pack(side="left")
        tk.Button(toolbar, text="Logout", command=self.logout, bg="#b91c1c", fg="white",
                  relief="flat", padx=16, pady=8).pack(side="right")
        tk.Label(body, text="Available Skills", bg="#eef2f7", fg="#172554",
                 font=("Segoe UI", 14, "bold")).pack(anchor="w", pady=(0, 8))
        frame = tk.Frame(body, bg="white")
        frame.pack(fill="both", expand=True)
        self.tree = ttk.Treeview(frame, columns=("id", "skill", "category", "description"),
                                 show="headings", height=18)
        for col, heading, width in [("id", "ID", 70), ("skill", "Skill", 220),
                                    ("category", "Category", 180), ("description", "Description", 500)]:
            self.tree.heading(col, text=heading)
            self.tree.column(col, width=width, anchor="w")
        scroll = ttk.Scrollbar(frame, orient="vertical", command=self.tree.yview)
        self.tree.configure(yscrollcommand=scroll.set)
        self.tree.pack(side="left", fill="both", expand=True, padx=8, pady=8)
        scroll.pack(side="right", fill="y", pady=8)
        self.status = tk.Label(body, text="", bg="#eef2f7", fg="#475569")
        self.status.pack(anchor="w", pady=(8, 0))

    def load_skills(self):
        try:
            with self.connect() as conn:
                with conn.cursor() as cur:
                    cur.execute("SELECT skill_id, skill_name, COALESCE(category,''), COALESCE(description,'') FROM skills ORDER BY skill_name")
                    rows = cur.fetchall()
            self.tree.delete(*self.tree.get_children())
            for row in rows:
                self.tree.insert("", "end", values=row)
            self.status.config(text=f"Showing {len(rows)} available skills.")
        except Exception as exc:
            messagebox.showerror("Database Error", str(exc))

    def selected_skill_id(self):
        selected = self.tree.selection()
        if not selected:
            messagebox.showwarning("Select a skill", "Select a skill from the list first.")
            return None
        return self.tree.item(selected[0], "values")[0]

    def add_offer(self):
        skill_id = self.selected_skill_id()
        if skill_id is None:
            return
        level = simpledialog.askstring("Offered Skill", "Proficiency level (Beginner / Intermediate / Advanced):", parent=self.root)
        if not level:
            return
        description = simpledialog.askstring("Offered Skill", "Short description (optional):", parent=self.root)
        try:
            with self.connect() as conn:
                with conn.cursor() as cur:
                    cur.execute("INSERT INTO user_skills (user_id, skill_id, proficiency_level, description) VALUES (%s,%s,%s,%s)",
                                (self.user_id, skill_id, level.strip(), description or None))
            messagebox.showinfo("Success", "Your offered skill was added.")
        except Exception as exc:
            messagebox.showerror("Could not add skill", str(exc))

    def add_wanted(self):
        skill_id = self.selected_skill_id()
        if skill_id is None:
            return
        level = simpledialog.askstring("Wanted Skill", "Desired level (Beginner / Intermediate / Advanced):", parent=self.root)
        if not level:
            return
        try:
            with self.connect() as conn:
                with conn.cursor() as cur:
                    cur.execute("INSERT INTO wanted_skills (user_id, skill_id, desired_level) VALUES (%s,%s,%s)",
                                (self.user_id, skill_id, level.strip()))
            messagebox.showinfo("Success", "Your wanted skill was added.")
        except Exception as exc:
            messagebox.showerror("Could not add skill", str(exc))

    def logout(self):
        for widget in self.root.winfo_children():
            widget.destroy()
        LoginScreen(self.root)


if __name__ == "__main__":
    root = tk.Tk()
    app = LoginScreen(root)
    root.mainloop()
