%{

#include "symbol_table.h" 

#define YYSTYPE symbol_info* 

extern FILE *yyin; 
int yyparse(void); 
int yylex(void); 
extern YYSTYPE yylval; 




symbol_table *st; 

int lines = 1; 

ofstream outlog; 



vector<pair<string, int> > decl_vars;
vector<pair<string, string> > param_info;
bool function_scope_pending = false;

ofstream errout; // [Lab3] error file stream: holds every error/warning message (<student ID>_error.txt), as the PDF requires
int error_count = 0; // [Lab3] number of errors found; printed at the end of both the log file and the error file

// [Lab3] writes one semantic error/warning to the log file and the error file in the sample's format, and counts it
void report_error(string msg)
{
	outlog<<"At line no: "<<lines<<" "<<msg<<endl<<endl; // [Lab3] the log file also shows the error, as in the sample log
	errout<<"At line no: "<<lines<<" "<<msg<<endl<<endl; // [Lab3] the error file holds all error/warning messages
	error_count++; // [Lab3] counted, so the total can be printed at the end of both files
}

// [Lab3] copies the semantic type (int/float/void/error) and the "array" mark from a child node to its parent,
// so the type of an expression travels up through rules like factor -> unary_expression -> term -> ...
void copy_type(symbol_info *to, symbol_info *from)
{
	to->set_data_type(from->get_data_type());
	to->set_symbol_kind(from->get_symbol_kind());
}

// [Lab3] true if an error was already reported for this operand (type "error"), or it is an array used without
// an index (already reported as "variable is of array type"). Such operands are not checked again, so that one
// error in an expression is not reported on several lines (PDF Output 2)
bool has_error(symbol_info *s)
{
	return s->get_data_type() == "error" || s->get_symbol_kind() == "array";
}

// [Lab3] true if the operand is a call of a void function (type "void"); then reports the error, because
// a void function cannot be called as a part of an expression (PDF Type Checking 6)
bool check_void(symbol_info *s)
{
	if (s->get_data_type() == "void")
	{
		report_error("void function cannot be called as a part of an expression");
		return true;
	}
	return false;
}

// [Lab3] true if the operand is the constant 0 (like 0, 0.0, -0, (0), -(0)), used for the
// "second operand of modulus and division should not be 0" check (PDF Type Checking 4)
bool is_zero_constant(symbol_info *s)
{
	string text = s->get_name();
	// [Lab3] remove unary + / - signs and brackets around the whole operand, so (0) and -(0) are seen as 0
	while (!text.empty())
	{
		if (text[0] == '+' || text[0] == '-')
		{
			text = text.substr(1); // [Lab3] a sign does not change whether the value is 0
		}
		else if (text[0] == '(' && text[text.length()-1] == ')')
		{
			// [Lab3] strip the brackets only if the first '(' matches the last ')', so "(a)+(0)" is not changed into "a)+(0"
			int depth = 0;
			int match = -1;
			for (int i = 0; i < (int)text.length(); i++)
			{
				if (text[i] == '(') depth++;
				else if (text[i] == ')') depth--;
				if (depth == 0)
				{
					match = i;
					break;
				}
			}
			if (match != (int)text.length()-1)
			{
				break; // [Lab3] the brackets do not enclose the whole operand
			}
			text = text.substr(1, text.length()-2);
		}
		else
		{
			break;
		}
	}
	if (text.empty())
	{
		return false;
	}
	char *end;
	double value = strtod(text.c_str(), &end);
	return *end == '\0' && value == 0.0; // [Lab3] the whole text must be a number, so variable names never match
}

// [Lab3] true for integer types: int, and char (char is an integer type in C), used for the
// "array index must be an integer", "modulus operands must be integers" and float-to-integer assignment checks
bool is_integer_type(string t)
{
	return t == "int" || t == "char";
}

// [Lab3] result type of an arithmetic operation (+, -, *, /): float if any operand is float, otherwise int
string arithmetic_type(symbol_info *a, symbol_info *b)
{
	if (a->get_data_type() == "float" || b->get_data_type() == "float")
	{
		return "float";
	}
	return "int";
}

void yyerror(char *s)
{
	outlog<<"At line "<<lines<<" "<<s<<endl<<endl;
	errout<<"At line "<<lines<<" "<<s<<endl<<endl; // [Lab3] a syntax error is an error too, so it also goes in the error file
	error_count++; // [Lab3] and it is counted in the total errors

    
    decl_vars.clear(); 
    param_info.clear(); 
    function_scope_pending = false; 
} 

%}


%token IF ELSE FOR WHILE DO BREAK INT CHAR FLOAT DOUBLE VOID RETURN SWITCH CASE DEFAULT CONTINUE PRINTLN ADDOP MULOP INCOP DECOP RELOP ASSIGNOP LOGICOP NOT LPAREN RPAREN LCURL RCURL LTHIRD RTHIRD COMMA SEMICOLON CONST_INT CONST_FLOAT ID 

%nonassoc LOWER_THAN_ELSE 
%nonassoc ELSE 


%%

start : program 
	{ 
		outlog<<"At line no: "<<lines<<" start : program "<<endl<<endl; 
		outlog<<"Symbol Table"<<endl<<endl; 
		
		
		st->print_all_scopes(outlog); 
	} 
	; 

program : program unit 
	{ 
		outlog<<"At line no: "<<lines<<" program : program unit "<<endl<<endl; 
		outlog<<$1->get_name()+"\n"+$2->get_name()<<endl<<endl; 
		
		$$ = new symbol_info($1->get_name()+"\n"+$2->get_name(),"program"); 
	} 
	| unit 
	{ 
		outlog<<"At line no: "<<lines<<" program : unit "<<endl<<endl; 
		outlog<<$1->get_name()<<endl<<endl; 
		
		$$ = new symbol_info($1->get_name(),"program"); 
	} 
	; 

unit : variable_decl 
	 { 
		outlog<<"At line no: "<<lines<<" unit : variable_decl "<<endl<<endl; 
		outlog<<$1->get_name()<<endl<<endl; 
		
		$$ = new symbol_info($1->get_name(),"unit"); 
	 } 
     | func_definition 
     { 
		outlog<<"At line no: "<<lines<<" unit : func_definition "<<endl<<endl; 
		outlog<<$1->get_name()<<endl<<endl; 
		
		$$ = new symbol_info($1->get_name(),"unit"); 
	 } 
     ; 

func_definition : type_specifier ID LPAREN param_list RPAREN 
		{ 
			symbol_info *f = new symbol_info($2->get_name(), "ID"); 
			f->set_symbol_kind("function"); 
			f->set_data_type($1->get_name()); 
			f->set_params(param_info);
			if (!st->insert(f)) // [Lab3] insert fails if the name is already declared in this scope
			{
				report_error("Multiple declaration of function "+$2->get_name()); // [Lab3] uniqueness check (PDF Uniqueness Checking 2)
				delete f; // [Lab3] f was not stored in the table, so free it
			}
			st->enter_scope();
			for (int i = 0; i < (int)param_info.size(); i++) 
			{ 
				if (param_info[i].second != "") 
				{ 
					symbol_info *p = new symbol_info(param_info[i].second, "ID"); 
					p->set_symbol_kind("variable"); 
					p->set_data_type(param_info[i].first); 
					st->insert(p); 
				} 
			} 
			param_info.clear(); 
			function_scope_pending = true; 
		} 
		compound_statement 
		{	 
			outlog<<"At line no: "<<lines<<" func_definition : type_specifier ID LPAREN param_list RPAREN compound_statement "<<endl<<endl; 
			outlog<<$1->get_name()<<" "<<$2->get_name()<<"("+$4->get_name()+")\n"<<$7->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name()+" "+$2->get_name()+"("+$4->get_name()+")\n"+$7->get_name(),"func_def");	 
			
			
            
            
		} 
		| type_specifier ID LPAREN RPAREN 
		{ 
			symbol_info *f = new symbol_info($2->get_name(), "ID"); 
			f->set_symbol_kind("function"); 
			f->set_data_type($1->get_name()); 
			vector<pair<string, string> > no_params; 
			f->set_params(no_params);
			if (!st->insert(f)) // [Lab3] insert fails if the name is already declared in this scope
			{
				report_error("Multiple declaration of function "+$2->get_name()); // [Lab3] uniqueness check (PDF Uniqueness Checking 2)
				delete f; // [Lab3] f was not stored in the table, so free it
			}
			st->enter_scope();
			function_scope_pending = true; 
		} 
		compound_statement 
		{ 
			
			outlog<<"At line no: "<<lines<<" func_definition : type_specifier ID LPAREN RPAREN compound_statement "<<endl<<endl; 
			outlog<<$1->get_name()<<" "<<$2->get_name()<<"()\n"<<$6->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name()+" "+$2->get_name()+"()\n"+$6->get_name(),"func_def");	 
			
			
            
            
		} 
 		; 

param_list : param_list COMMA type_specifier ID 
		{ 
			outlog<<"At line no: "<<lines<<" param_list : param_list COMMA type_specifier ID "<<endl<<endl; 
			outlog<<$1->get_name()<<","<<$3->get_name()<<" "<<$4->get_name()<<endl<<endl; 
					
			$$ = new symbol_info($1->get_name()+","+$3->get_name()+" "+$4->get_name(),"param_list");

            // [Lab3] check whether an earlier parameter of this function has the same name (PDF Uniqueness Checking 2)
            for (int i = 0; i < (int)param_info.size(); i++)
            {
                if (param_info[i].second == $4->get_name())
                {
                    // [Lab3] $-1 is the function's ID: param_list always comes right after "type_specifier ID LPAREN" in func_definition
                    report_error("Multiple declaration of variable "+$4->get_name()+" in parameter of "+$-1->get_name());
                    break; // [Lab3] report it only once for this parameter
                }
            }

			param_info.push_back(make_pair($3->get_name(), $4->get_name()));
		} 
		| param_list COMMA type_specifier 
		{ 
			outlog<<"At line no: "<<lines<<" param_list : param_list COMMA type_specifier "<<endl<<endl; 
			outlog<<$1->get_name()<<","<<$3->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name()+","+$3->get_name(),"param_list"); 
			
            
            
			param_info.push_back(make_pair($3->get_name(), string(""))); 
		} 
 		| type_specifier ID 
 		{ 
			outlog<<"At line no: "<<lines<<" param_list : type_specifier ID "<<endl<<endl; 
			outlog<<$1->get_name()<<" "<<$2->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name()+" "+$2->get_name(),"param_list"); 
			
            
            
			param_info.push_back(make_pair($1->get_name(), $2->get_name())); 
		} 
		| type_specifier 
		{ 
			outlog<<"At line no: "<<lines<<" param_list : type_specifier "<<endl<<endl; 
			outlog<<$1->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name(),"param_list"); 
			
            
            
			param_info.push_back(make_pair($1->get_name(), string(""))); 
		} 
 		; 

compound_statement : LCURL 
			{ 
				if (!function_scope_pending) 
				{ 
					st->enter_scope(); 
				} 
				function_scope_pending = false; 
			} 
			statements RCURL 
			{  
 		    	outlog<<"At line no: "<<lines<<" compound_statement : LCURL statements RCURL "<<endl<<endl; 
				outlog<<"{\n"+$3->get_name()+"\n}"<<endl<<endl; 
				
				$$ = new symbol_info("{\n"+$3->get_name()+"\n}","comp_stmnt"); 
				
                
                
                
				st->print_all_scopes(outlog); 
				st->exit_scope(); 
 		    } 
 		    | LCURL RCURL 
 		    {  
				if (!function_scope_pending) 
				{ 
					st->enter_scope(); 
				} 
				function_scope_pending = false; 
 		    	outlog<<"At line no: "<<lines<<" compound_statement : LCURL RCURL "<<endl<<endl; 
				outlog<<"{\n}"<<endl<<endl; 
				
				$$ = new symbol_info("{\n}","comp_stmnt"); 
				
				
                
				st->print_all_scopes(outlog); 
				st->exit_scope(); 
 		    } 
 		    ; 
 		    
variable_decl : type_specifier declaration_list SEMICOLON 
		 { 
			outlog<<"At line no: "<<lines<<" variable_decl : type_specifier declaration_list SEMICOLON "<<endl<<endl; 
			outlog<<$1->get_name()<<" "<<$2->get_name()<<";"<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name()+" "+$2->get_name()+";","var_dec");

			// [Lab3] a variable cannot be of type void (message and placement as in the sample error file)
			if ($1->get_name() == "void")
			{
				report_error("variable type can not be void ");
			}

			for (int i = 0; i < (int)decl_vars.size(); i++)
			{ 
				symbol_info *v = new symbol_info(decl_vars[i].first, "ID"); 
				if (decl_vars[i].second >= 0) 
				{ 
					v->set_symbol_kind("array"); 
					v->set_array_size(decl_vars[i].second); 
				} 
				else 
				{ 
					v->set_symbol_kind("variable"); 
				} 
				v->set_data_type($1->get_name());
				if ($1->get_name() == "void")
				{
					v->set_data_type("error"); // [Lab3] a void variable is stored with type "error", as in the sample symbol table
				}
				if (!st->insert(v)) // [Lab3] insert fails if the same ID is already in the current scope
				{
					report_error("Multiple declaration of variable "+decl_vars[i].first); // [Lab3] PDF Uniqueness Checking 2
					delete v; // [Lab3] v was not stored in the table, so free it
				}
			}
			decl_vars.clear();
		 } 
 		 ; 

type_specifier : INT 
		{ 
			outlog<<"At line no: "<<lines<<" type_specifier : INT "<<endl<<endl; 
			outlog<<"int"<<endl<<endl; 
			
			$$ = new symbol_info("int","type"); 
	    } 
 		| FLOAT 
 		{ 
			outlog<<"At line no: "<<lines<<" type_specifier : FLOAT "<<endl<<endl; 
			outlog<<"float"<<endl<<endl; 
			
			$$ = new symbol_info("float","type"); 
	    } 
 		| VOID 
 		{ 
			outlog<<"At line no: "<<lines<<" type_specifier : VOID "<<endl<<endl; 
			outlog<<"void"<<endl<<endl; 
			
			$$ = new symbol_info("void","type"); 
	    } 
		| CHAR 
 		{ 
			outlog<<"At line no: "<<lines<<" type_specifier : CHAR "<<endl<<endl; 
			outlog<<"char"<<endl<<endl; 
			
			$$ = new symbol_info("char","type"); 
	    } 
 		; 

declaration_list : declaration_list COMMA ID 
		  { 
 		  	outlog<<"At line no: "<<lines<<" declaration_list : declaration_list COMMA ID "<<endl<<endl; 
 		  	outlog<<$1->get_name()+","<<$3->get_name()<<endl<<endl; 

            
			decl_vars.push_back(make_pair($3->get_name(), -1)); 
			$$ = new symbol_info($1->get_name()+","+$3->get_name(),"decl_list"); 
			
 		  } 
 		  | declaration_list COMMA ID LTHIRD CONST_INT RTHIRD 
 		  { 
 		  	outlog<<"At line no: "<<lines<<" declaration_list : declaration_list COMMA ID LTHIRD CONST_INT RTHIRD "<<endl<<endl; 
 		  	outlog<<$1->get_name()+","<<$3->get_name()<<"["<<$5->get_name()<<"]"<<endl<<endl; 

            
			decl_vars.push_back(make_pair($3->get_name(), atoi($5->get_name().c_str()))); 
			$$ = new symbol_info($1->get_name()+","+$3->get_name()+"["+$5->get_name()+"]","decl_list"); 
			
 		  } 
 		  |ID 
 		  { 
 		  	outlog<<"At line no: "<<lines<<" declaration_list : ID "<<endl<<endl; 
			outlog<<$1->get_name()<<endl<<endl; 

            
			decl_vars.push_back(make_pair($1->get_name(), -1)); 
			$$ = new symbol_info($1->get_name(),"decl_list"); 
			
 		  } 
 		  | ID LTHIRD CONST_INT RTHIRD 
 		  { 
 		  	outlog<<"At line no: "<<lines<<" declaration_list : ID LTHIRD CONST_INT RTHIRD "<<endl<<endl; 
			outlog<<$1->get_name()<<"["<<$3->get_name()<<"]"<<endl<<endl; 

            
			decl_vars.push_back(make_pair($1->get_name(), atoi($3->get_name().c_str()))); 
			$$ = new symbol_info($1->get_name()+"["+$3->get_name()+"]","decl_list"); 
            
 		  } 
 		  ; 
 		  

statements : statement 
	   { 
	    	outlog<<"At line no: "<<lines<<" statements : statement "<<endl<<endl; 
			outlog<<$1->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name(),"stmnts"); 
	   } 
	   | statements statement 
	   { 
	    	outlog<<"At line no: "<<lines<<" statements : statements statement "<<endl<<endl; 
			outlog<<$1->get_name()<<"\n"<<$2->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name()+"\n"+$2->get_name(),"stmnts"); 
	   } 
	   ; 
	   
statement : variable_decl 
	  { 
	    	outlog<<"At line no: "<<lines<<" statement : variable_decl "<<endl<<endl; 
			outlog<<$1->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name(),"stmnt"); 
	  } 
	  | func_definition 
	  { 
	  		outlog<<"At line no: "<<lines<<" statement : func_definition "<<endl<<endl; 
            outlog<<$1->get_name()<<endl<<endl; 

            $$ = new symbol_info($1->get_name(),"stmnt"); 
	  		
	  } 
	  | expression_statement 
	  { 
	    	outlog<<"At line no: "<<lines<<" statement : expression_statement "<<endl<<endl; 
			outlog<<$1->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name(),"stmnt"); 
	  } 
	  | compound_statement 
	  { 
	    	outlog<<"At line no: "<<lines<<" statement : compound_statement "<<endl<<endl; 
			outlog<<$1->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name(),"stmnt"); 
	  } 
	  | FOR LPAREN expression_statement expression_statement expression RPAREN statement 
	  { 
	    	outlog<<"At line no: "<<lines<<" statement : FOR LPAREN expression_statement expression_statement expression RPAREN statement "<<endl<<endl; 
			outlog<<"for("<<$3->get_name()<<$4->get_name()<<$5->get_name()<<")\n"<<$7->get_name()<<endl<<endl; 
			
			$$ = new symbol_info("for("+$3->get_name()+$4->get_name()+$5->get_name()+")\n"+$7->get_name(),"stmnt"); 
	  } 
	  | IF LPAREN expression RPAREN statement %prec LOWER_THAN_ELSE 
	  { 
	    	outlog<<"At line no: "<<lines<<" statement : IF LPAREN expression RPAREN statement "<<endl<<endl; 
			outlog<<"if("<<$3->get_name()<<")\n"<<$5->get_name()<<endl<<endl; 
			
			$$ = new symbol_info("if("+$3->get_name()+")\n"+$5->get_name(),"stmnt"); 
	  } 
	  | IF LPAREN expression RPAREN statement ELSE statement 
	  { 
	    	outlog<<"At line no: "<<lines<<" statement : IF LPAREN expression RPAREN statement ELSE statement "<<endl<<endl; 
			outlog<<"if("<<$3->get_name()<<")\n"<<$5->get_name()<<"\nelse\n"<<$7->get_name()<<endl<<endl; 
			
			$$ = new symbol_info("if("+$3->get_name()+")\n"+$5->get_name()+"\nelse\n"+$7->get_name(),"stmnt"); 
	  } 
	  | WHILE LPAREN expression RPAREN statement 
	  { 
	    	outlog<<"At line no: "<<lines<<" statement : WHILE LPAREN expression RPAREN statement "<<endl<<endl; 
			outlog<<"while("<<$3->get_name()<<")\n"<<$5->get_name()<<endl<<endl; 
			
			$$ = new symbol_info("while("+$3->get_name()+")\n"+$5->get_name(),"stmnt"); 
	  } 
	  | PRINTLN LPAREN ID RPAREN SEMICOLON 
	  { 
	    	outlog<<"At line no: "<<lines<<" statement : PRINTLN LPAREN ID RPAREN SEMICOLON "<<endl<<endl; 
			outlog<<"printf("<<$3->get_name()<<");"<<endl<<endl;  
			
			$$ = new symbol_info("printf("+$3->get_name()+");","stmnt");

			// [Lab3] the variable printed must be declared (PDF Uniqueness Checking 1)
			if (st->lookup($3) == NULL)
			{
				report_error("Undeclared variable "+$3->get_name());
			}
	  } 
	  | RETURN expression SEMICOLON 
	  { 
	    	outlog<<"At line no: "<<lines<<" statement : RETURN expression SEMICOLON "<<endl<<endl; 
			outlog<<"return "<<$2->get_name()<<";"<<endl<<endl; 
			
			$$ = new symbol_info("return "+$2->get_name()+";","stmnt"); 
	  } 
	  ; 
	  
expression_statement : SEMICOLON 
			{ 
				outlog<<"At line no: "<<lines<<" expression_statement : SEMICOLON "<<endl<<endl; 
				outlog<<";"<<endl<<endl; 
				
				$$ = new symbol_info(";","expr_stmt"); 
	        }			 
			| expression SEMICOLON  
			{ 
				outlog<<"At line no: "<<lines<<" expression_statement : expression SEMICOLON "<<endl<<endl; 
				outlog<<$1->get_name()<<";"<<endl<<endl; 
				
				$$ = new symbol_info($1->get_name()+";","expr_stmt"); 
	        } 
			; 
	  
variable : ID 	 
      { 
	    outlog<<"At line no: "<<lines<<" variable : ID "<<endl<<endl; 
		outlog<<$1->get_name()<<endl<<endl; 
			
		$$ = new symbol_info($1->get_name(),"varbl");

		symbol_info *found = st->lookup($1); // [Lab3] find the ID in the current scope or its parent scopes
		if (found == NULL)
		{
			report_error("Undeclared variable "+$1->get_name()); // [Lab3] PDF Uniqueness Checking 1
			$$->set_data_type("error"); // [Lab3] mark as error so this one error is not reported again later in the expression
		}
		else if (found->get_symbol_kind() == "array")
		{
			report_error("variable is of array type : "+$1->get_name()); // [Lab3] array used without an index (PDF Array Index 1)
			$$->set_data_type(found->get_data_type());
			$$->set_symbol_kind("array"); // [Lab3] remembered so a function call still reports this argument as a type mismatch, as in the sample
		}
		else if (found->get_symbol_kind() == "function")
		{
			// [Lab3] a function name used as a variable (no call): it is not a declared variable (PDF Uniqueness Checking 1)
			report_error("variable is of function type : "+$1->get_name());
			$$->set_data_type("error"); // [Lab3] so this one error is not reported again later in the expression
		}
		else
		{
			$$->set_data_type(found->get_data_type()); // [Lab3] the type of the variable, used for type checking
		}
	 }
	 | ID LTHIRD expression RTHIRD
	 {
	 	outlog<<"At line no: "<<lines<<" variable : ID LTHIRD expression RTHIRD "<<endl<<endl;
		outlog<<$1->get_name()<<"["<<$3->get_name()<<"]"<<endl<<endl;

		$$ = new symbol_info($1->get_name()+"["+$3->get_name()+"]","varbl");

		symbol_info *found = st->lookup($1); // [Lab3] find the ID in the current scope or its parent scopes
		if (found == NULL)
		{
			report_error("Undeclared variable "+$1->get_name()); // [Lab3] PDF Uniqueness Checking 1
			$$->set_data_type("error");
		}
		else if (found->get_symbol_kind() != "array")
		{
			report_error("variable is not of array type : "+$1->get_name()); // [Lab3] index used with a non-array (PDF Array Index 1)
			$$->set_data_type("error");
		}
		else if (has_error($3))
		{
			$$->set_data_type(found->get_data_type()); // [Lab3] the index already has a reported error, so do not report again
		}
		else if (check_void($3))
		{
			$$->set_data_type("error"); // [Lab3] void function call used as index; error reported by check_void
		}
		else if (!is_integer_type($3->get_data_type())) // [Lab3] int or char index is allowed (char is an integer type)
		{
			report_error("array index is not of integer type : "+$1->get_name()); // [Lab3] PDF Type Checking 2
			$$->set_data_type("error");
		}
		else
		{
			$$->set_data_type(found->get_data_type()); // [Lab3] an indexed array element has the array's type
		}
	 }
	 ; 
	 
expression : logic_expression 
	   { 
	    	outlog<<"At line no: "<<lines<<" expression : logic_expression "<<endl<<endl; 
			outlog<<$1->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name(),"expr");
			copy_type($$, $1); // [Lab3] pass the expression type up
	   }
	   | variable ASSIGNOP logic_expression
	   {
	    	outlog<<"At line no: "<<lines<<" expression : variable ASSIGNOP logic_expression "<<endl<<endl;
			outlog<<$1->get_name()<<"="<<$3->get_name()<<endl<<endl;

			$$ = new symbol_info($1->get_name()+"="+$3->get_name(),"expr");

			// [Lab3] type checking of the assignment operator's two operands
			if (has_error($1) || has_error($3))
			{
				$$->set_data_type("error"); // [Lab3] an error was already reported for an operand, so no second error for this expression
			}
			else if (check_void($3))
			{
				$$->set_data_type("error"); // [Lab3] void function on the right side of "=" (PDF Type Checking 6)
			}
			else if (is_integer_type($1->get_data_type()) && $3->get_data_type() == "float") // [Lab3] int or char variable (both integer types)
			{
				report_error("Warning: Assignment of float value into variable of integer type"); // [Lab3] PDF Type Conversion 1
				$$->set_data_type("error");
			}
			else if ($1->get_data_type() != $3->get_data_type()
				&& !(is_integer_type($1->get_data_type()) && is_integer_type($3->get_data_type()))
				&& !($1->get_data_type() == "float" && is_integer_type($3->get_data_type())))
			{
				// [Lab3] operands not consistent (PDF Type Checking 1). Allowed: int and char into each other (both integer types),
				// and an integer value into a float variable (a normal conversion)
				report_error("Type mismatch in assignment");
				$$->set_data_type("error");
			}
			else
			{
				$$->set_data_type($1->get_data_type()); // [Lab3] the assignment expression has the type of the variable
			}
	   }
	   ; 
			
logic_expression : rel_expression 
	     { 
	    	outlog<<"At line no: "<<lines<<" logic_expression : rel_expression "<<endl<<endl; 
			outlog<<$1->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name(),"lgc_expr");
			copy_type($$, $1); // [Lab3] pass the expression type up
	     }
		 | rel_expression LOGICOP rel_expression
		 {
	    	outlog<<"At line no: "<<lines<<" logic_expression : rel_expression LOGICOP rel_expression "<<endl<<endl;
			outlog<<$1->get_name()<<$2->get_name()<<$3->get_name()<<endl<<endl;

			$$ = new symbol_info($1->get_name()+$2->get_name()+$3->get_name(),"lgc_expr");

			if (has_error($1) || has_error($3) || check_void($1) || check_void($3))
			{
				$$->set_data_type("error"); // [Lab3] error already reported for an operand (or a void call used here)
			}
			else
			{
				$$->set_data_type("int"); // [Lab3] the result of a LOGICOP operation is int (PDF Type Conversion 2)
			}
	     }
		 ; 
			
rel_expression	: simple_expression 
		{ 
	    	outlog<<"At line no: "<<lines<<" rel_expression : simple_expression "<<endl<<endl; 
			outlog<<$1->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name(),"rel_expr");
			copy_type($$, $1); // [Lab3] pass the expression type up
	    }
		| simple_expression RELOP simple_expression
		{
	    	outlog<<"At line no: "<<lines<<" rel_expression : simple_expression RELOP simple_expression "<<endl<<endl;
			outlog<<$1->get_name()<<$2->get_name()<<$3->get_name()<<endl<<endl;

			$$ = new symbol_info($1->get_name()+$2->get_name()+$3->get_name(),"rel_expr");

			if (has_error($1) || has_error($3) || check_void($1) || check_void($3))
			{
				$$->set_data_type("error"); // [Lab3] error already reported for an operand (or a void call used here)
			}
			else
			{
				$$->set_data_type("int"); // [Lab3] the result of a RELOP operation is int (PDF Type Conversion 2)
			}
	    }
		; 
				
simple_expression : term 
          { 
	    	outlog<<"At line no: "<<lines<<" simple_expression : term "<<endl<<endl; 
			outlog<<$1->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name(),"simp_expr");
			copy_type($$, $1); // [Lab3] pass the expression type up

	      }
		  | simple_expression ADDOP term
		  {
	    	outlog<<"At line no: "<<lines<<" simple_expression : simple_expression ADDOP term "<<endl<<endl;
			outlog<<$1->get_name()<<$2->get_name()<<$3->get_name()<<endl<<endl;

			$$ = new symbol_info($1->get_name()+$2->get_name()+$3->get_name(),"simp_expr");

			if (has_error($1) || has_error($3) || check_void($1) || check_void($3))
			{
				$$->set_data_type("error"); // [Lab3] error already reported for an operand (or a void call used here)
			}
			else
			{
				$$->set_data_type(arithmetic_type($1, $3)); // [Lab3] float if any operand is float, else int
			}
	      }
		  ; 
					
term :	unary_expression 
     { 
	    	outlog<<"At line no: "<<lines<<" term : unary_expression "<<endl<<endl; 
			outlog<<$1->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name(),"term");
			copy_type($$, $1); // [Lab3] pass the expression type up

	 }
     |  term MULOP unary_expression
     {
	    	outlog<<"At line no: "<<lines<<" term : term MULOP unary_expression "<<endl<<endl;
			outlog<<$1->get_name()<<$2->get_name()<<$3->get_name()<<endl<<endl;

			$$ = new symbol_info($1->get_name()+$2->get_name()+$3->get_name(),"term");

			if (has_error($1) || has_error($3) || check_void($1) || check_void($3))
			{
				$$->set_data_type("error"); // [Lab3] error already reported for an operand (or a void call used here)
			}
			else if ($2->get_name() == "%")
			{
				if (!is_integer_type($1->get_data_type()) || !is_integer_type($3->get_data_type())) // [Lab3] int or char operands are integers
				{
					report_error("Non-Integer operand on modulus operator"); // [Lab3] both operands of % must be integers (PDF Type Checking 3)
					$$->set_data_type("error");
				}
				else if (is_zero_constant($3))
				{
					report_error("Modulus by Zero"); // [Lab3] second operand of % must not be 0 (PDF Type Checking 4)
					$$->set_data_type("error");
				}
				else
				{
					$$->set_data_type("int"); // [Lab3] integer % integer gives int
				}
			}
			else if ($2->get_name() == "/" && is_zero_constant($3))
			{
				report_error("Division by Zero"); // [Lab3] second operand of / must not be 0 (PDF Type Checking 4)
				$$->set_data_type("error");
			}
			else
			{
				$$->set_data_type(arithmetic_type($1, $3)); // [Lab3] * and /: float if any operand is float, else int
			}
	 }
     ; 

unary_expression : ADDOP unary_expression  
		 { 
	    	outlog<<"At line no: "<<lines<<" unary_expression : ADDOP unary_expression "<<endl<<endl; 
			outlog<<$1->get_name()<<$2->get_name()<<endl<<endl; 
			
			$$ = new symbol_info($1->get_name()+$2->get_name(),"un_expr");

			if (!has_error($2) && check_void($2))
			{
				$$->set_data_type("error"); // [Lab3] void function call used with unary + or - (PDF Type Checking 6)
			}
			else
			{
				copy_type($$, $2); // [Lab3] unary + / - keep the operand's type
			}
	     }
		 | NOT unary_expression
		 {
	    	outlog<<"At line no: "<<lines<<" unary_expression : NOT unary_expression "<<endl<<endl;
			outlog<<"!"<<$2->get_name()<<endl<<endl;

			$$ = new symbol_info("!"+$2->get_name(),"un_expr");

			if (has_error($2) || check_void($2))
			{
				$$->set_data_type("error"); // [Lab3] error already reported for the operand (or a void call used here)
			}
			else
			{
				$$->set_data_type("int"); // [Lab3] the result of logical not is int
			}
	     }
		 | factor_info
		 {
	    	outlog<<"At line no: "<<lines<<" unary_expression : factor_info "<<endl<<endl; // [Lab3] removed an extra space after factor_info so the log matches the sample log exactly
			outlog<<$1->get_name()<<endl<<endl;

			$$ = new symbol_info($1->get_name(),"un_expr");
			copy_type($$, $1); // [Lab3] pass the expression type up
	     }
		 ;
factor_info : factor	{
	    outlog<<"At line no: "<<lines<<" factor_info : factor "<<endl<<endl;
		outlog<<$1->get_name()<<endl<<endl;

		$$ = new symbol_info($1->get_name(),"fctr_info");
		copy_type($$, $1); // [Lab3] pass the expression type up
	}
factor	: variable 
    { 
	    outlog<<"At line no: "<<lines<<" factor : variable "<<endl<<endl; 
		outlog<<$1->get_name()<<endl<<endl; 
			
		$$ = new symbol_info($1->get_name(),"fctr");
		copy_type($$, $1); // [Lab3] pass the variable's type up
	}
	| ID LPAREN argument_list RPAREN
	{
	    outlog<<"At line no: "<<lines<<" factor : ID LPAREN argument_list RPAREN "<<endl<<endl;
		outlog<<$1->get_name()<<"("<<$3->get_name()<<")"<<endl<<endl;

		$$ = new symbol_info($1->get_name()+"("+$3->get_name()+")","fctr");

		// [Lab3] function call checks (PDF Type Checking 5, Function Parameter 1 and 2)
		symbol_info *func = st->lookup($1); // [Lab3] find the function in the current scope or its parent scopes
		if (func == NULL)
		{
			report_error("Undeclared function: "+$1->get_name()); // [Lab3] the called function is not declared
			$$->set_data_type("error");
		}
		else if (func->get_symbol_kind() != "function")
		{
			report_error("A function call cannot be made with non-function type identifier : "+$1->get_name()); // [Lab3] PDF Function Parameter 2
			$$->set_data_type("error");
		}
		else
		{
			vector<pair<string, string> > params = func->get_params(); // [Lab3] (type, name) of each parameter in the definition
			vector<pair<string, string> > args = $3->get_params(); // [Lab3] (type, array mark) of each argument, collected in arguments
			bool call_error = false;
			if (params.size() != args.size())
			{
				report_error("Inconsistencies in number of arguments in function call: "+$1->get_name()); // [Lab3] wrong number of arguments
				call_error = true;
			}
			else
			{
				for (int i = 0; i < (int)args.size(); i++)
				{
					if (args[i].second == "array")
					{
						// [Lab3] an array passed without an index does not match a parameter (as in the sample)
						report_error("argument "+to_string(i+1)+" type mismatch in function call: "+$1->get_name());
						call_error = true;
					}
					else if (args[i].first == "error")
					{
						call_error = true; // [Lab3] this argument already has a reported error, so do not report it again
					}
					else if (args[i].first == "void")
					{
						report_error("void function cannot be called as a part of an expression"); // [Lab3] void call used as an argument (PDF Type Checking 6)
						call_error = true;
					}
					else if (args[i].first != params[i].first)
					{
						// [Lab3] argument type is not the type of the parameter in the definition
						report_error("argument "+to_string(i+1)+" type mismatch in function call: "+$1->get_name());
						call_error = true;
					}
				}
			}
			if (call_error)
			{
				$$->set_data_type("error"); // [Lab3] error already reported for this call, so it causes no more errors in the expression
			}
			else
			{
				$$->set_data_type(func->get_data_type()); // [Lab3] a call has the function's return type (void is checked where it is used)
			}
		}
	}
	| LPAREN expression RPAREN
	{
	   	outlog<<"At line no: "<<lines<<" factor : LPAREN expression RPAREN "<<endl<<endl;
		outlog<<"("<<$2->get_name()<<")"<<endl<<endl;

		$$ = new symbol_info("("+$2->get_name()+")","fctr");
		copy_type($$, $2); // [Lab3] brackets keep the type of the expression inside
	}
	| CONST_INT
	{
	    outlog<<"At line no: "<<lines<<" factor : CONST_INT "<<endl<<endl;
		outlog<<$1->get_name()<<endl<<endl;

		$$ = new symbol_info($1->get_name(),"fctr");
		$$->set_data_type("int"); // [Lab3] an integer constant has type int
	}
	| CONST_FLOAT
	{
	    outlog<<"At line no: "<<lines<<" factor : CONST_FLOAT "<<endl<<endl;
		outlog<<$1->get_name()<<endl<<endl;

		$$ = new symbol_info($1->get_name(),"fctr");
		$$->set_data_type("float"); // [Lab3] a floating point constant has type float
	}
	| variable INCOP
	{
	    outlog<<"At line no: "<<lines<<" factor : variable INCOP "<<endl<<endl;
		outlog<<$1->get_name()<<"++"<<endl<<endl;

		$$ = new symbol_info($1->get_name()+"++","fctr");
		copy_type($$, $1); // [Lab3] x++ has the type of x
	}
	| variable DECOP
	{
	    outlog<<"At line no: "<<lines<<" factor : variable DECOP "<<endl<<endl;
		outlog<<$1->get_name()<<"--"<<endl<<endl;

		$$ = new symbol_info($1->get_name()+"--","fctr");
		copy_type($$, $1); // [Lab3] x-- has the type of x
	}
	; 
	
argument_list : arguments 
			  { 
					outlog<<"At line no: "<<lines<<" argument_list : arguments "<<endl<<endl; 
					outlog<<$1->get_name()<<endl<<endl; 
						
					$$ = new symbol_info($1->get_name(),"arg_list");
					$$->set_params($1->get_params()); // [Lab3] pass the collected argument types up to the function call
			  }
			  | 
			  { 
					outlog<<"At line no: "<<lines<<" argument_list :  "<<endl<<endl; 
					outlog<<""<<endl<<endl; 
						
					$$ = new symbol_info("","arg_list"); 
			  } 
			  ; 
	
arguments : arguments COMMA logic_expression 
		  { 
				outlog<<"At line no: "<<lines<<" arguments : arguments COMMA logic_expression "<<endl<<endl; 
				outlog<<$1->get_name()<<","<<$3->get_name()<<endl<<endl; 
						
				$$ = new symbol_info($1->get_name()+","+$3->get_name(),"arg");
				vector<pair<string, string> > args = $1->get_params(); // [Lab3] types of the earlier arguments
				args.push_back(make_pair($3->get_data_type(), $3->get_symbol_kind())); // [Lab3] add this argument's (type, array mark)
				$$->set_params(args);
		  }
	      | logic_expression
	      {
				outlog<<"At line no: "<<lines<<" arguments : logic_expression "<<endl<<endl;
				outlog<<$1->get_name()<<endl<<endl;

				$$ = new symbol_info($1->get_name(),"arg");
				vector<pair<string, string> > args; // [Lab3] start the list of argument types with the first argument
				args.push_back(make_pair($1->get_data_type(), $1->get_symbol_kind()));
				$$->set_params(args);
		  }
	      ; 
 


%%

int main(int argc, char *argv[]) 
{ 
	if(argc != 2)  
	{ 
		cout<<"Please input file name"<<endl; 
		return 0; 
	} 
	yyin = fopen(argv[1], "r"); 
	outlog.open("22301191_log.txt", ios::trunc);
	errout.open("22301191_error.txt", ios::trunc); // [Lab3] second output file: <student ID>_error.txt (PDF Output 1)

	if(yyin == NULL) 
	{ 
		cout<<"Couldn't open file"<<endl; 
		return 0; 
	} 
	
	st = new symbol_table(10); 
	st->enter_scope(); 

	yyparse(); 
	
	outlog<<endl<<"Total lines: "<<lines<<endl;
	outlog<<"Total errors: "<<error_count<<endl; // [Lab3] error count at the end of the log file (PDF Output 1)
	errout<<"Total errors: "<<error_count<<endl; // [Lab3] error count at the end of the error file (PDF Output 1)

	outlog.close();
	errout.close(); // [Lab3] close the error file
	
	fclose(yyin); 
	
	return 0; 
} 